import { pool } from '../../db/pool.js';
import { getLocalDateString, getPreviousDateString } from '../../utils/timezone.js';
import * as rewardsRepo from './rewards.repository.js';

function normalizeDateStr(val) {
  if (!val) return null;
  if (val instanceof Date) return val.toISOString().slice(0, 10);
  return String(val).slice(0, 10);
}

/**
 * Computes next streak_days based on patient's local calendar date.
 */
export function computeNextStreak(currentStreak, lastStreakDate, todayLocal) {
  const yesterdayLocal = getPreviousDateString(todayLocal);
  const lastStr = normalizeDateStr(lastStreakDate);

  if (lastStr === todayLocal) {
    return currentStreak > 0 ? currentStreak : 1;
  }
  if (lastStr === yesterdayLocal) {
    return currentStreak + 1;
  }
  return 1;
}

export function createGamificationService({ repo = rewardsRepo } = {}) {
  return {
    async awardActivity(patientId, points, timeZone = 'Africa/Cairo', client = pool) {
      const profile = await repo.lockPatientProfileForUpdate(patientId, client);
      if (!profile) {
        return { points_earned: 0, streak_days: 0 };
      }

      const todayLocal = getLocalDateString(new Date(), timeZone);
      const nextStreak = computeNextStreak(
        profile.streak_days,
        profile.last_streak_date,
        todayLocal
      );

      const updated = await repo.updatePointsAndStreak(
        patientId,
        {
          pointsDelta: points,
          streakDays: nextStreak,
          lastStreakDate: todayLocal,
        },
        client
      );

      const metrics = await repo.getBadgeEvaluationMetrics(patientId, client);
      const toAward = [];

      for (const badge of metrics.unearnedBadges || []) {
        if (badge.code === 'STREAK_7' && updated.streak_days >= 7) {
          toAward.push(badge.id);
        } else if (
          badge.code === 'TARGET_MASTER' &&
          metrics.recentGlucose.length >= 5 &&
          metrics.recentGlucose.every((v) => v >= metrics.tirLow && v <= metrics.tirHigh)
        ) {
          toAward.push(badge.id);
        } else if (badge.code === 'CHECKIN_PRO' && metrics.checkinsCount >= 1) {
          toAward.push(badge.id);
        } else if (badge.code === 'ACTIVITY_HERO' && metrics.weeklyActivityMin >= 150) {
          toAward.push(badge.id);
        }
      }

      if (toAward.length > 0) {
        await repo.awardBadges(patientId, toAward, client);
      }

      return {
        points_earned: points,
        total_points: updated.points,
        streak_days: updated.streak_days,
      };
    },
  };
}

export const gamificationService = createGamificationService();
