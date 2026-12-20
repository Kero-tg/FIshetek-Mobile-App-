import { ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { getLocalDateString, localDateTimeToUtc } from '../../utils/timezone.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as medsRepo from './medications.repository.js';

/**
 * Generates scheduled_at UTC instants for a medication on a given local date.
 */
export async function generateScheduleForDay(
  medication,
  localDateStr,
  timeZone,
  repo = medsRepo,
  client,
  { futureOnly = false } = {}
) {
  if (medication.repeat_rule === 'as_needed') return [];
  const times = Array.isArray(medication.times_json) ? medication.times_json : [];
  if (times.length === 0) return [];

  const nowMs = Date.now();
  const scheduledDates = times
    .map((hhmm) => localDateTimeToUtc(localDateStr, hhmm, timeZone))
    .filter((d) => !futureOnly || d.getTime() > nowMs);

  if (scheduledDates.length === 0) return [];
  return repo.insertScheduledLogsBulk(medication.id, medication.patient_id, scheduledDates, client);
}

export function createMedicationsService({
  repo = medsRepo,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async listMedications(user, query) {
      const targetPatientId = user.role === ROLES.PATIENT ? user.id : query.patient_id;
      const tz =
        user.role === ROLES.PATIENT
          ? user.timezone
          : await repo.getPatientTimezone(targetPatientId);
      const localDate = getLocalDateString(new Date(), tz);
      const dayStart = localDateTimeToUtc(localDate, '00:00', tz);
      const dayEnd = new Date(dayStart.getTime() + 24 * 60 * 60 * 1000);

      const data = await repo.listActiveMedicationsWithDayLogs(
        targetPatientId,
        dayStart,
        dayEnd
      );
      const adherence_percent = await repo.calculateAdherencePercent(targetPatientId, 7);
      return { data, adherence_percent };
    },

    async createMedication(user, payload) {
      return runTransaction(async (client) => {
        const medication = await repo.insertMedication(
          {
            patient_id: user.id,
            ...payload,
            last_modified_by: user.id,
            last_modified_at: new Date(),
          },
          client
        );

        const localDate = getLocalDateString(new Date(), user.timezone);
        await generateScheduleForDay(medication, localDate, user.timezone, repo, client);

        return { medication };
      });
    },

    async logDose(user, medicationId, { scheduled_at }) {
      return runTransaction(async (client) => {
        const med = await repo.findMedicationByIdForPatient(medicationId, user.id, client);
        if (!med) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Medication not found');
        }

        let log = null;
        let newlyTaken = false;
        const targetScheduledAt = scheduled_at ? new Date(scheduled_at) : null;
        const existingLog = await repo.findDoseLogForUpdate(
          medicationId,
          user.id,
          targetScheduledAt,
          client
        );

        if (existingLog) {
          const updated = await repo.markDoseLogTakenIfNotTaken(existingLog.id, client);
          if (updated) {
            log = updated;
            newlyTaken = true;
          } else {
            log = await repo.findDoseLogById(existingLog.id, client);
          }
        } else if (!targetScheduledAt && med.repeat_rule !== 'as_needed') {
          // Guard against double-tapping "Take Now" on scheduled meds once all today's doses are taken
          const localDate = getLocalDateString(new Date(), user.timezone);
          const dayStart = localDateTimeToUtc(localDate, '00:00', user.timezone);
          const dayEnd = new Date(dayStart.getTime() + 24 * 60 * 60 * 1000);
          const todayLog = await repo.findTodayLatestDoseLog?.(
            medicationId,
            user.id,
            dayStart,
            dayEnd,
            client
          );
          if (todayLog) {
            log = todayLog;
          } else {
            const adHoc = await repo.insertAdHocTakenLog(medicationId, user.id, new Date(), client);
            log = adHoc;
            newlyTaken = Boolean(adHoc);
          }
        } else {
          const adHoc = await repo.insertAdHocTakenLog(
            medicationId,
            user.id,
            targetScheduledAt || new Date(),
            client
          );
          if (adHoc) {
            log = adHoc;
            newlyTaken = true;
          } else {
            log = await repo.findDoseLogForUpdate(
              medicationId,
              user.id,
              targetScheduledAt || new Date(),
              client
            );
          }
        }

        let pointsEarned = 0;
        if (newlyTaken) {
          const gam = await awardPointsFn(user.id, 10, user.timezone, client);
          pointsEarned = gam.points_earned ?? 10;
        }

        const adherence_percent = await repo.calculateAdherencePercent(user.id, 7, client);
        return { log, adherence_percent, points_earned: pointsEarned };
      });
    },

    async deactivateMedication(userId, medicationId) {
      const removed = await repo.deactivateMedication(medicationId, userId);
      if (!removed) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Medication not found');
      }
      return { deactivated: true };
    },
  };
}

export const medicationsService = createMedicationsService();
