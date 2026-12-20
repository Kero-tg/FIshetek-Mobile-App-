import { pool } from '../../db/pool.js';

export async function getPatientRewardsSummary(patientId, client = pool) {
  const { rows: profileRows } = await client.query(
    `SELECT points, streak_days FROM patient_profiles WHERE user_id = $1 LIMIT 1`,
    [patientId]
  );
  const profile = profileRows[0] || null;
  if (!profile) return null;

  const { rows: badges } = await client.query(
    `SELECT b.code, b.title, b.subtitle,
            (ub.id IS NOT NULL) AS earned,
            ub.earned_at
     FROM badges b
     LEFT JOIN user_badges ub ON ub.badge_id = b.id AND ub.patient_id = $1
     ORDER BY b.code ASC`,
    [patientId]
  );

  const { rows: offers } = await client.query(
    `SELECT id, title, partner_name, points_cost
     FROM reward_offers
     WHERE is_active = TRUE
     ORDER BY points_cost ASC`
  );

  return {
    points: profile.points,
    streak_days: profile.streak_days,
    badges,
    offers,
  };
}

export async function lockPatientProfileForUpdate(patientId, client) {
  const { rows } = await client.query(
    `SELECT user_id, points, streak_days, last_streak_date
     FROM patient_profiles
     WHERE user_id = $1
     FOR UPDATE`,
    [patientId]
  );
  return rows[0] || null;
}

export async function updatePointsAndStreak(
  patientId,
  { pointsDelta, streakDays, lastStreakDate },
  client = pool
) {
  const { rows } = await client.query(
    `UPDATE patient_profiles
     SET points = points + $2,
         streak_days = $3,
         last_streak_date = $4
     WHERE user_id = $1
     RETURNING points, streak_days, last_streak_date`,
    [patientId, pointsDelta, streakDays, lastStreakDate]
  );
  return rows[0];
}

export async function getBadgeEvaluationMetrics(patientId, client = pool) {
  const { rows: unearnedBadges } = await client.query(
    `SELECT b.*
     FROM badges b
     WHERE NOT EXISTS (
       SELECT 1 FROM user_badges ub WHERE ub.badge_id = b.id AND ub.patient_id = $1
     )`,
    [patientId]
  );
  if (unearnedBadges.length === 0) return { unearnedBadges: [] };

  const { rows: glucoseRows } = await client.query(
    `SELECT value_primary
     FROM vital_readings
     WHERE patient_id = $1 AND vital_type = 'glucose'
     ORDER BY recorded_at DESC
     LIMIT 5`,
    [patientId]
  );

  const { rows: planRows } = await client.query(
    `SELECT glucose_low, tir_high FROM follow_up_plans WHERE patient_id = $1 LIMIT 1`,
    [patientId]
  );

  const { rows: checkinRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM daily_checkins WHERE patient_id = $1`,
    [patientId]
  );

  const { rows: activityRows } = await client.query(
    `SELECT COALESCE(SUM(duration_min), 0)::int AS weekly_minutes
     FROM activity_logs
     WHERE patient_id = $1 AND recorded_at >= NOW() - INTERVAL '7 days'`,
    [patientId]
  );

  return {
    unearnedBadges,
    recentGlucose: glucoseRows.map((r) => Number(r.value_primary)),
    tirLow: planRows[0]?.glucose_low ?? 70,
    tirHigh: planRows[0]?.tir_high ?? 180,
    checkinsCount: checkinRows[0]?.total ?? 0,
    weeklyActivityMin: activityRows[0]?.weekly_minutes ?? 0,
  };
}

export async function awardBadges(patientId, badgeIds, client = pool) {
  for (const badgeId of badgeIds) {
    await client.query(
      `INSERT INTO user_badges (patient_id, badge_id)
       VALUES ($1, $2)
       ON CONFLICT (patient_id, badge_id) DO NOTHING`,
      [patientId, badgeId]
    );
  }
}

export async function findActiveOfferById(offerId, client = pool) {
  const { rows } = await client.query(
    `SELECT id, title, partner_name, points_cost
     FROM reward_offers
     WHERE id = $1 AND is_active = TRUE
     LIMIT 1`,
    [offerId]
  );
  return rows[0] || null;
}

export async function deductPatientPoints(patientId, pointsCost, client = pool) {
  const { rows } = await client.query(
    `UPDATE patient_profiles
     SET points = points - $2
     WHERE user_id = $1
     RETURNING points`,
    [patientId, pointsCost]
  );
  return rows[0]?.points ?? 0;
}

export async function insertRedemption(
  { patient_id, offer_id, points_spent, voucher_code },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO reward_redemptions (patient_id, offer_id, points_spent, voucher_code)
     VALUES ($1, $2, $3, $4)
     RETURNING *`,
    [patient_id, offer_id, points_spent, voucher_code]
  );
  return rows[0];
}

export async function listActiveStreakPatients(client = pool) {
  const { rows } = await client.query(
    `SELECT pp.user_id, pp.streak_days, pp.last_streak_date::text AS last_streak_date, u.timezone
     FROM patient_profiles pp
     JOIN users u ON u.id = pp.user_id
     WHERE pp.streak_days > 0`
  );
  return rows;
}

export async function resetPatientStreaks(patientIds, client = pool) {
  if (!patientIds || patientIds.length === 0) return 0;
  const { rowCount } = await client.query(
    `UPDATE patient_profiles SET streak_days = 0 WHERE user_id = ANY($1::uuid[])`,
    [patientIds]
  );
  return rowCount;
}
