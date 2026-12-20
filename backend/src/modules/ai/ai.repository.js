import { pool } from '../../db/pool.js';

export async function getPatientAiContext(patientId, client = pool) {
  const { rows: profileRows } = await client.query(
    `SELECT u.full_name, u.language, pp.diabetes_type, pp.points, pp.streak_days,
            fp.glucose_low, fp.tir_high, fp.glucose_high, fp.plan_notes
     FROM users u
     JOIN patient_profiles pp ON pp.user_id = u.id
     LEFT JOIN follow_up_plans fp ON fp.patient_id = u.id
     WHERE u.id = $1
     LIMIT 1`,
    [patientId]
  );
  const profile = profileRows[0] || null;
  if (!profile) return null;

  const { rows: condRows } = await client.query(
    `SELECT condition_name FROM patient_conditions WHERE patient_id = $1`,
    [patientId]
  );

  const { rows: vitalSummaryRows } = await client.query(
    `SELECT vital_type,
            COUNT(*)::int AS count,
            ROUND(AVG(value_primary)::numeric, 1)::float AS avg_val,
            MIN(value_primary)::float AS min_val,
            MAX(value_primary)::float AS max_val
     FROM vital_readings
     WHERE patient_id = $1 AND recorded_at >= NOW() - INTERVAL '30 days'
     GROUP BY vital_type`,
    [patientId]
  );

  const { rows: recentAlerts } = await client.query(
    `SELECT severity, title, created_at
     FROM alerts
     WHERE patient_id = $1 AND created_at >= NOW() - INTERVAL '14 days'
     ORDER BY created_at DESC
     LIMIT 5`,
    [patientId]
  );

  const { rows: recentSymptoms } = await client.query(
    `SELECT symptoms_json, severity, recorded_at
     FROM symptom_logs
     WHERE patient_id = $1 AND recorded_at >= NOW() - INTERVAL '14 days'
     ORDER BY recorded_at DESC
     LIMIT 5`,
    [patientId]
  );

  const { rows: history } = await client.query(
    `SELECT sender, content, created_at
     FROM ai_messages
     WHERE patient_id = $1
     ORDER BY created_at DESC
     LIMIT 6`,
    [patientId]
  );

  return {
    profile,
    conditions: condRows.map((c) => c.condition_name),
    vitalsSummary: vitalSummaryRows,
    recentAlerts,
    recentSymptoms,
    recentHistory: history.reverse(),
  };
}

export async function insertAiMessage({ patient_id, sender, content }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO ai_messages (patient_id, sender, content)
     VALUES ($1, $2, $3)
     RETURNING *`,
    [patient_id, sender, content]
  );
  return rows[0];
}

export async function listAiHistory(patientId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT id, sender, content, created_at
     FROM ai_messages
     WHERE patient_id = $1
     ORDER BY created_at DESC
     LIMIT $2 OFFSET $3`,
    [patientId, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM ai_messages WHERE patient_id = $1`,
    [patientId]
  );
  return { rows, total: countRows[0]?.total ?? 0 };
}
