import { PERMISSION_VALUES, ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import { alertEngineService, evaluateVitalMeasurement } from '../alerts/alertEngine.service.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as vitalsRepo from './vitals.repository.js';

export function createVitalsService({
  repo = vitalsRepo,
  alertEngine = alertEngineService,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async listVitals(user, query, patientLink = null) {
      const targetPatientId = user.role === ROLES.PATIENT ? user.id : query.patient_id;
      let allowGlucose = true;
      let allowOtherVitals = true;

      if (user.role !== ROLES.PATIENT) {
        const perms = patientLink?.permissions_json || {};
        allowGlucose = perms.glucose_readings === PERMISSION_VALUES.ALLOWED;
        allowOtherVitals = perms.bp_and_weight === PERMISSION_VALUES.ALLOWED;

        if (query.type === 'glucose' && !allowGlucose) {
          throw new AppError(403, ERROR_CODES.CONSENT_DENIED, 'Access to glucose_readings is not permitted');
        }
        if (query.type && query.type !== 'glucose' && !allowOtherVitals) {
          throw new AppError(403, ERROR_CODES.CONSENT_DENIED, 'Access to bp_and_weight is not permitted');
        }
        if (!query.type && !allowGlucose && !allowOtherVitals) {
          throw new AppError(403, ERROR_CODES.CONSENT_DENIED, 'No vital reading categories are shared');
        }
      }

      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listVitals({
        patientId: targetPatientId,
        type: query.type || null,
        allowGlucose,
        allowOtherVitals,
        limit,
        offset,
      });
      return formatPaginated(rows, total, page, limit);
    },

    async logVital(user, payload) {
      const recordedAt = payload.recorded_at ? new Date(payload.recorded_at) : new Date();

      return runTransaction(async (client) => {
        const ctx = await alertEngine.resolveContext(user.id, client);
        if (!ctx) {
          throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Complete patient profile before logging vitals');
        }

        let weightBaselines = null;
        if (payload.vital_type === 'weight' && ctx.conditionsSet.has('HeartFailure')) {
          weightBaselines = await repo.getWeightBaselines(user.id, recordedAt, client);
        }

        const evalResult = evaluateVitalMeasurement({
          vital_type: payload.vital_type,
          value_primary: payload.value_primary,
          value_secondary: payload.value_secondary,
          pef_personal_best: ctx.profile.pef_personal_best,
          conditionsSet: ctx.conditionsSet,
          thresholds: ctx.thresholds,
          weightBaselines,
        });

        const reading = await repo.insertVitalReading(
          {
            patient_id: user.id,
            vital_type: payload.vital_type,
            value_primary: payload.value_primary,
            value_secondary: payload.value_secondary ?? null,
            tag: payload.tag ?? null,
            note: payload.note ?? null,
            source: payload.source || 'manual',
            status: evalResult.status,
            recorded_at: recordedAt,
          },
          client
        );

        if (payload.vital_type === 'weight') {
          await repo.updateLatestPatientWeight(user.id, payload.value_primary, recordedAt, client);
        }

        let alertTriggered = null;
        if (evalResult.severity) {
          const createdAlert = await alertEngine.createAndRouteAlert({
            patientId: user.id,
            patientName: ctx.profile.full_name,
            readingId: reading.id,
            severity: evalResult.severity,
            title: evalResult.title,
            detail: evalResult.detail,
            thresholds: ctx.thresholds,
            autoShare: ctx.profile.emergency_alerts_auto_share,
            client,
          });
          alertTriggered = {
            id: createdAlert.id,
            severity: createdAlert.severity,
            title: createdAlert.title,
          };
        }

        const gamification = await awardPointsFn(user.id, 10, user.timezone, client);

        return {
          reading,
          status: evalResult.status,
          alert_triggered: alertTriggered,
          follow_up_prompt: evalResult.follow_up_prompt,
          needs_personal_best: evalResult.needs_personal_best,
          points_earned: gamification.points_earned ?? 10,
        };
      });
    },
  };
}

export const vitalsService = createVitalsService();
