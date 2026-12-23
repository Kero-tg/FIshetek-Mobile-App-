import * as rewardsRepo from '../modules/rewards/rewards.repository.js';
import { getLocalDateString, getPreviousDateString } from '../utils/timezone.js';

/**
 * Resets streak_days = 0 for patients who missed a full local calendar day without activity.
 */
export async function runDailyStreakReset({ repo = rewardsRepo } = {}) {
  const patients = await repo.listActiveStreakPatients();
  const expiredIds = [];

  for (const p of patients) {
    const todayLocal = getLocalDateString(new Date(), p.timezone);
    const yesterdayLocal = getPreviousDateString(todayLocal);
    if (!p.last_streak_date || p.last_streak_date < yesterdayLocal) {
      expiredIds.push(p.user_id);
    }
  }

  return repo.resetPatientStreaks(expiredIds);
}
