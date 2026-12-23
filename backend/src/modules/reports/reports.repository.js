import { pool } from '../../db/pool.js';

export async function getReadingsForWindow(patientId, vitalType, sinceDate, client = pool) {
  const { rows } = await client.query(
    `SELECT id, vital_type, value_primary, value_secondary, tag, status, recorded_at
     FROM vital_readings
     WHERE patient_id = $1
       AND vital_type = $2
       AND recorded_at >= $3
     ORDER BY recorded_at ASC`,
    [patientId, vitalType, sinceDate]
  );
  return rows;
}

export async function getPatientReportMeta(patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT u.full_name, fp.glucose_low, fp.tir_high, fp.glucose_critical_low
     FROM users u
     LEFT JOIN follow_up_plans fp ON fp.patient_id = u.id
     WHERE u.id = $1
     LIMIT 1`,
    [patientId]
  );
  return rows[0] || null;
}

export async function insertReportExport(
  { token, patient_id, requested_by, range, format, file_path, expires_at },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO report_exports (token, patient_id, requested_by, range, format, file_path, expires_at)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING *`,
    [token, patient_id, requested_by, range, format, file_path, expires_at]
  );
  return rows[0];
}

export async function findValidExportByToken(token, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM report_exports
     WHERE token = $1 AND expires_at > NOW()
     LIMIT 1`,
    [token]
  );
  return rows[0] || null;
}
