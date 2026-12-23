import { pool } from '../../db/pool.js';

export async function insertSymptomLog(
  { patient_id, reading_id = null, symptoms_json, severity, note = null },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO symptom_logs (patient_id, reading_id, symptoms_json, severity, note)
     VALUES ($1, $2, $3::jsonb, $4, $5)
     RETURNING *`,
    [patient_id, reading_id, JSON.stringify(symptoms_json), severity, note]
  );
  return rows[0];
}

export async function listSymptomLogs(patientId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM symptom_logs
     WHERE patient_id = $1
     ORDER BY recorded_at DESC
     LIMIT $2 OFFSET $3`,
    [patientId, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM symptom_logs WHERE patient_id = $1`,
    [patientId]
  );
  return { rows, total: countRows[0]?.total ?? 0 };
}
