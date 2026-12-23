import { pool } from '../../db/pool.js';

export async function insertMealLog(
  { patient_id, meal_type, items, carbs = null, hydration_liters = null },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO meal_logs (patient_id, meal_type, items, carbs, hydration_liters)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [patient_id, meal_type.trim(), items.trim(), carbs?.trim() ?? null, hydration_liters]
  );
  return rows[0];
}

export async function insertActivityLog(
  { patient_id, activity_name, duration_min = 0, intensity = 'Moderate', sleep_hours = null },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO activity_logs (patient_id, activity_name, duration_min, intensity, sleep_hours)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING *`,
    [patient_id, activity_name.trim(), duration_min, intensity, sleep_hours]
  );
  return rows[0];
}

export async function getLifestyleSummary(patientId, dayStartUtc, dayEndUtc, client = pool) {
  const { rows: meals } = await client.query(
    `SELECT * FROM meal_logs WHERE patient_id = $1 ORDER BY recorded_at DESC LIMIT 20`,
    [patientId]
  );
  const { rows: activities } = await client.query(
    `SELECT * FROM activity_logs WHERE patient_id = $1 ORDER BY recorded_at DESC LIMIT 20`,
    [patientId]
  );
  const { rows: hydrationRows } = await client.query(
    `SELECT COALESCE(SUM(hydration_liters), 0)::float AS today_hydration_liters
     FROM meal_logs
     WHERE patient_id = $1 AND recorded_at >= $2 AND recorded_at < $3`,
    [patientId, dayStartUtc, dayEndUtc]
  );
  const { rows: sleepRows } = await client.query(
    `SELECT sleep_hours
     FROM activity_logs
     WHERE patient_id = $1 AND sleep_hours IS NOT NULL
     ORDER BY recorded_at DESC
     LIMIT 1`,
    [patientId]
  );
  const { rows: metaRows } = await client.query(
    `SELECT pp.gender, fp.fluid_limit_liters, u.timezone
     FROM patient_profiles pp
     JOIN users u ON u.id = pp.user_id
     LEFT JOIN follow_up_plans fp ON fp.patient_id = pp.user_id
     WHERE pp.user_id = $1
     LIMIT 1`,
    [patientId]
  );

  return {
    meals,
    activities,
    today_hydration_liters: hydrationRows[0]?.today_hydration_liters ?? 0,
    latest_sleep_hours: sleepRows[0]?.sleep_hours ?? null,
    gender: metaRows[0]?.gender ?? null,
    fluid_limit_liters: metaRows[0]?.fluid_limit_liters ?? null,
  };
}
