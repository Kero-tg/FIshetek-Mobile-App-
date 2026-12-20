import { LIFESTYLE_DEFAULTS, resolveHydrationTarget } from '../../config/clinicalDefaults.js';
import { ROLES } from '../../constants/enums.js';
import { withTransaction } from '../../db/transaction.js';
import { getLocalDateString, localDateTimeToUtc } from '../../utils/timezone.js';
import * as medsRepo from '../medications/medications.repository.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as lifestyleRepo from './lifestyle.repository.js';

export function createLifestyleService({
  repo = lifestyleRepo,
  medsRepository = medsRepo,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async getSummary(user, query) {
      const targetPatientId = user.role === ROLES.PATIENT ? user.id : query.patient_id;
      const tz =
        user.role === ROLES.PATIENT
          ? user.timezone
          : await medsRepository.getPatientTimezone(targetPatientId);
      const localDate = getLocalDateString(new Date(), tz);
      const dayStart = localDateTimeToUtc(localDate, '00:00', tz);
      const dayEnd = new Date(dayStart.getTime() + 24 * 60 * 60 * 1000);

      const summary = await repo.getLifestyleSummary(targetPatientId, dayStart, dayEnd);
      const hydrationTarget = resolveHydrationTarget(
        { fluid_limit_liters: summary.fluid_limit_liters },
        summary.gender
      );

      return {
        meals: summary.meals,
        activities: summary.activities,
        today_hydration_liters: summary.today_hydration_liters,
        latest_sleep_hours: summary.latest_sleep_hours,
        targets: {
          sleep_target_hours: LIFESTYLE_DEFAULTS.sleep_target_hours,
          sleep_range: LIFESTYLE_DEFAULTS.sleep_range_label,
          ...hydrationTarget,
        },
      };
    },

    async logMeal(user, payload) {
      return runTransaction(async (client) => {
        const meal_log = await repo.insertMealLog(
          { patient_id: user.id, ...payload },
          client
        );
        const gam = await awardPointsFn(user.id, 5, user.timezone, client);
        return { meal_log, points_earned: gam.points_earned ?? 5 };
      });
    },

    async logActivity(user, payload) {
      return runTransaction(async (client) => {
        const activity_log = await repo.insertActivityLog(
          { patient_id: user.id, ...payload },
          client
        );
        const gam = await awardPointsFn(user.id, 10, user.timezone, client);
        return { activity_log, points_earned: gam.points_earned ?? 10 };
      });
    },
  };
}

export const lifestyleService = createLifestyleService();
