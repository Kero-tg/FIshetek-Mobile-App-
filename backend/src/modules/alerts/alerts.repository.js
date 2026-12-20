import { pool } from '../../db/pool.js';

/**
 * Loads patient profile, conditions, and follow-up plan in one clean repository query bundle.
 */
export async function getPatientClinicalContext(patientId, client = pool) {
  const { rows: profileRows } = await client.query(
    `SELECT pp.user_id, pp.pef_personal_best, pp.emergency_alerts_auto_share, pp.gender, u.full_name
     FROM patient_profiles pp
     JOIN users u ON u.id = pp.user_id
     WHERE pp.user_id = $1
     LIMIT 1`,
    [patientId]
  );
  const profile = profileRows[0] || null;
  if (!profile) return null;

  const { rows: condRows } = await client.query(
    `SELECT condition_name FROM patient_conditions WHERE patient_id = $1`,
    [patientId]
  );
  const { rows: planRows } = await client.query(
    `SELECT * FROM follow_up_plans WHERE patient_id = $1 LIMIT 1`,
    [patientId]
  );

  return {
    profile,
    conditions: condRows.map((r) => r.condition_name),
    plan: planRows[0] || null,
  };
}

export async function insertAlert(
  { patient_id, reading_id = null, symptom_log_id = null, checkin_id = null, severity, title, detail },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO alerts (
       patient_id, reading_id, symptom_log_id, checkin_id, severity, title, detail
     ) VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING *`,
    [patient_id, reading_id, symptom_log_id, checkin_id, severity, title, detail]
  );
  return rows[0];
}

export async function findLatestAlertByReadingId(readingId, patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM alerts
     WHERE reading_id = $1 AND patient_id = $2
     ORDER BY created_at DESC
     LIMIT 1`,
    [readingId, patientId]
  );
  return rows[0] || null;
}

export async function escalateAlertToCritical(
  alertId,
  patientId,
  symptomLogId,
  extraDetail,
  client = pool
) {
  const { rows } = await client.query(
    `UPDATE alerts
     SET severity = 'Critical',
         symptom_log_id = $3,
         title = REPLACE(title, 'Warning:', 'Critical:'),
         detail = detail || ' — Escalated: ' || $4
     WHERE id = $1 AND patient_id = $2
     RETURNING *`,
    [alertId, patientId, symptomLogId, extraDetail]
  );
  return rows[0] || null;
}

/**
 * Records patient acknowledgement timestamp; NEVER deletes the alert row (Rule 5).
 */
export async function dismissAlertByPatient(alertId, patientId, client = pool) {
  const { rows } = await client.query(
    `UPDATE alerts
     SET patient_acknowledged_at = COALESCE(patient_acknowledged_at, NOW())
     WHERE id = $1 AND patient_id = $2
     RETURNING id, patient_acknowledged_at`,
    [alertId, patientId]
  );
  return rows[0] || null;
}

export async function listAlertsForPatient(patientId, { severity, limit, offset }, client = pool) {
  const params = [patientId];
  let whereSql = 'WHERE a.patient_id = $1';
  if (severity) {
    params.push(severity);
    whereSql += ` AND a.severity = $${params.length}`;
  }

  const { rows } = await client.query(
    `SELECT a.*, u.full_name AS patient_name
     FROM alerts a
     JOIN users u ON u.id = a.patient_id
     ${whereSql}
     ORDER BY a.created_at DESC
     LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM alerts a ${whereSql}`,
    params
  );

  return { rows, total: countRows[0]?.total ?? 0 };
}

/**
 * Lists alerts across all actively linked patients (or filtered by one linked patient_id).
 */
export async function listAlertsForLinkedUser(
  linkedUserId,
  { patientId = null, severity = null, limit, offset },
  client = pool
) {
  const params = [linkedUserId];
  let whereSql = 'WHERE pl.linked_user_id = $1 AND pl.revoked_at IS NULL';

  if (patientId) {
    params.push(patientId);
    whereSql += ` AND a.patient_id = $${params.length}`;
  }
  if (severity) {
    params.push(severity);
    whereSql += ` AND a.severity = $${params.length}`;
  }

  const { rows } = await client.query(
    `SELECT a.*, u.full_name AS patient_name
     FROM alerts a
     JOIN patient_links pl ON pl.patient_id = a.patient_id
     JOIN users u ON u.id = a.patient_id
     ${whereSql}
     ORDER BY a.created_at DESC
     LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total
     FROM alerts a
     JOIN patient_links pl ON pl.patient_id = a.patient_id
     ${whereSql}`,
    params
  );

  return { rows, total: countRows[0]?.total ?? 0 };
}
