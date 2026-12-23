import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { alertEngineService, evaluateVitalMeasurement } from '../alerts/alertEngine.service.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as vitalsRepo from '../vitals/vitals.repository.js';
import * as devicesRepo from './devices.repository.js';

export function createDevicesService({
  repo = devicesRepo,
  vitalsRepository = vitalsRepo,
  alertEngine = alertEngineService,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async listDevices(patientId) {
      const data = await repo.listDevicesForPatient(patientId);
      return { data };
    },

    async registerDevice(patientId, payload) {
      const device = await repo.insertDevice({ patient_id: patientId, ...payload });
      return { device };
    },

    async syncDevice(user, deviceId, readings) {
      return runTransaction(async (client) => {
        const device = await repo.findDeviceByIdForPatient(deviceId, user.id, client);
        if (!device) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Connected device not found');
        }

        const ctx = await alertEngine.resolveContext(user.id, client);
        if (!ctx) {
          throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Complete patient profile before syncing');
        }

        let syncedCount = 0;
        let skippedDuplicates = 0;
        const alertsTriggered = [];

        // Sort chronologically so sequential weight readings compare cleanly
        const sorted = [...readings].sort(
          (a, b) => new Date(a.recorded_at).getTime() - new Date(b.recorded_at).getTime()
        );

        for (const item of sorted) {
          const recordedAt = new Date(item.recorded_at);
          let weightBaselines = null;
          if (item.vital_type === 'weight' && ctx.conditionsSet.has('HeartFailure')) {
            weightBaselines = await vitalsRepository.getWeightBaselines(user.id, recordedAt, client);
          }

          const evalResult = evaluateVitalMeasurement({
            vital_type: item.vital_type,
            value_primary: item.value_primary,
            value_secondary: item.value_secondary,
            pef_personal_best: ctx.profile.pef_personal_best,
            conditionsSet: ctx.conditionsSet,
            thresholds: ctx.thresholds,
            weightBaselines,
          });

          const inserted = await repo.insertSyncedReadingIfNew(
            {
              patient_id: user.id,
              device_id: device.id,
              vital_type: item.vital_type,
              value_primary: item.value_primary,
              value_secondary: item.value_secondary ?? null,
              tag: item.tag ?? null,
              status: evalResult.status,
              recorded_at: recordedAt,
            },
            client
          );

          if (!inserted) {
            skippedDuplicates += 1;
            continue;
          }

          syncedCount += 1;
          if (item.vital_type === 'weight') {
            await vitalsRepository.updateLatestPatientWeight(user.id, item.value_primary, recordedAt, client);
          }

          if (evalResult.severity) {
            const alert = await alertEngine.createAndRouteAlert({
              patientId: user.id,
              patientName: ctx.profile.full_name,
              readingId: inserted.id,
              severity: evalResult.severity,
              title: evalResult.title,
              detail: evalResult.detail,
              thresholds: ctx.thresholds,
              autoShare: ctx.profile.emergency_alerts_auto_share,
              client,
            });
            alertsTriggered.push({
              id: alert.id,
              severity: alert.severity,
              title: alert.title,
              reading_id: inserted.id,
            });
          }
        }

        await repo.touchDeviceLastSynced(device.id, client);

        let pointsEarned = 0;
        if (syncedCount > 0) {
          const gam = await awardPointsFn(user.id, syncedCount * 10, user.timezone, client);
          pointsEarned = gam.points_earned ?? syncedCount * 10;
        }

        return {
          synced_count: syncedCount,
          skipped_duplicates: skippedDuplicates,
          alerts_triggered: alertsTriggered,
          points_earned: pointsEarned,
        };
      });
    },
  };
}

export const devicesService = createDevicesService();
