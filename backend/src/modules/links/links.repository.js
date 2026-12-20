import { pool } from '../../db/pool.js';

export async function findPatientByShareCode(shareCode, client = pool) {
  const { rows } = await client.query(
    `SELECT pp.user_id AS patient_id, u.full_name
     FROM patient_profiles pp
     JOIN users u ON u.id = pp.user_id
     WHERE pp.share_code = $1
     LIMIT 1`,
    [shareCode.trim()]
  );
  return rows[0] || null;
}

export async function hasRequesterProfile(userId, role, client = pool) {
  const table = role === 'Doctor' ? 'doctor_profiles' : 'caregiver_profiles';
  const { rows } = await client.query(
    `SELECT 1 FROM ${table} WHERE user_id = $1 LIMIT 1`,
    [userId]
  );
  return rows.length > 0;
}

export async function findActiveLink(patientId, linkedUserId, client = pool) {
  const { rows } = await client.query(
    `SELECT id, patient_id, linked_user_id, linked_role, permissions_json, created_at
     FROM patient_links
     WHERE patient_id = $1 AND linked_user_id = $2 AND revoked_at IS NULL
     LIMIT 1`,
    [patientId, linkedUserId]
  );
  return rows[0] || null;
}

export async function findPendingRequest(patientId, requesterId, client = pool) {
  const { rows } = await client.query(
    `SELECT id, status FROM link_requests
     WHERE patient_id = $1 AND requester_id = $2 AND status = 'pending'
     LIMIT 1`,
    [patientId, requesterId]
  );
  return rows[0] || null;
}

export async function createLinkRequest({ patient_id, requester_id, requester_role }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO link_requests (patient_id, requester_id, requester_role, status)
     VALUES ($1, $2, $3, 'pending')
     RETURNING id, patient_id, requester_id, requester_role, status, created_at`,
    [patient_id, requester_id, requester_role]
  );
  return rows[0];
}

export async function listPendingRequestsForPatient(patientId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT lr.id, lr.requester_id, u.full_name AS requester_name,
            lr.requester_role, lr.status, lr.created_at
     FROM link_requests lr
     JOIN users u ON u.id = lr.requester_id
     WHERE lr.patient_id = $1 AND lr.status = 'pending'
     ORDER BY lr.created_at DESC
     LIMIT $2 OFFSET $3`,
    [patientId, limit, offset]
  );
  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM link_requests WHERE patient_id = $1 AND status = 'pending'`,
    [patientId]
  );
  return { rows, total: countRows[0]?.total ?? 0 };
}

export async function findLinkRequestByIdForPatient(requestId, patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT lr.*, u.full_name AS requester_name
     FROM link_requests lr
     JOIN users u ON u.id = lr.requester_id
     WHERE lr.id = $1 AND lr.patient_id = $2
     LIMIT 1`,
    [requestId, patientId]
  );
  return rows[0] || null;
}

export async function updateLinkRequestStatus(requestId, status, client = pool) {
  const { rows } = await client.query(
    `UPDATE link_requests
     SET status = $1, responded_at = NOW()
     WHERE id = $2
     RETURNING *`,
    [status, requestId]
  );
  return rows[0] || null;
}

export async function insertPatientLink(
  { patient_id, linked_user_id, linked_role, permissions_json },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO patient_links (patient_id, linked_user_id, linked_role, permissions_json)
     VALUES ($1, $2, $3, $4::jsonb)
     RETURNING *`,
    [patient_id, linked_user_id, linked_role, JSON.stringify(permissions_json)]
  );
  return rows[0];
}

export async function getPatientSharingSettings(patientId, client = pool) {
  const { rows: profileRows } = await client.query(
    `SELECT share_code, emergency_alerts_auto_share
     FROM patient_profiles
     WHERE user_id = $1
     LIMIT 1`,
    [patientId]
  );
  const profile = profileRows[0] || null;
  if (!profile) return null;

  const { rows: linkedUsers } = await client.query(
    `SELECT pl.id AS link_id, pl.linked_user_id AS user_id, u.full_name,
            pl.linked_role AS role, pl.permissions_json AS permissions, pl.created_at
     FROM patient_links pl
     JOIN users u ON u.id = pl.linked_user_id
     WHERE pl.patient_id = $1 AND pl.revoked_at IS NULL
     ORDER BY pl.created_at DESC`,
    [patientId]
  );

  return { profile, linkedUsers };
}

export async function updateEmergencyAutoShare(patientId, enabled, client = pool) {
  const { rows } = await client.query(
    `UPDATE patient_profiles
     SET emergency_alerts_auto_share = $1
     WHERE user_id = $2
     RETURNING emergency_alerts_auto_share`,
    [enabled, patientId]
  );
  return rows[0]?.emergency_alerts_auto_share ?? enabled;
}

export async function updateAllActiveLinkPermissions(patientId, patch, client = pool) {
  const { rows } = await client.query(
    `UPDATE patient_links
     SET permissions_json = permissions_json || $1::jsonb
     WHERE patient_id = $2 AND revoked_at IS NULL
     RETURNING permissions_json`,
    [JSON.stringify(patch), patientId]
  );
  return rows[0]?.permissions_json || null;
}

export async function updateSingleLinkPermissions(linkId, patientId, patch, client = pool) {
  const { rows } = await client.query(
    `UPDATE patient_links
     SET permissions_json = permissions_json || $1::jsonb
     WHERE id = $2 AND patient_id = $3 AND revoked_at IS NULL
     RETURNING permissions_json`,
    [JSON.stringify(patch), linkId, patientId]
  );
  return rows[0]?.permissions_json || null;
}

export async function revokePatientLink(linkId, patientId, client = pool) {
  const { rowCount } = await client.query(
    `UPDATE patient_links
     SET revoked_at = NOW()
     WHERE id = $1 AND patient_id = $2 AND revoked_at IS NULL`,
    [linkId, patientId]
  );
  return rowCount > 0;
}

export async function listCaregiverPatients(caregiverId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT
       pp.user_id AS id,
       u.full_name AS name,
       EXTRACT(YEAR FROM AGE(CURRENT_DATE, pp.dob))::int AS age,
       COALESCE(
         (SELECT array_agg(pc.condition_name ORDER BY pc.condition_name)
          FROM patient_conditions pc WHERE pc.patient_id = pp.user_id),
         ARRAY[]::condition_name[]
       ) AS conditions,
       pl.permissions_json AS permissions,
       CASE
         WHEN EXISTS (
           SELECT 1 FROM alerts a
           WHERE a.patient_id = pp.user_id
             AND a.severity = 'Critical'
             AND (a.patient_acknowledged_at IS NULL OR a.created_at >= NOW() - INTERVAL '24 hours')
         ) THEN 'Needs attention'
         ELSE 'Stable'
       END AS status
     FROM patient_links pl
     JOIN patient_profiles pp ON pp.user_id = pl.patient_id
     JOIN users u ON u.id = pp.user_id
     WHERE pl.linked_user_id = $1
       AND pl.revoked_at IS NULL
     ORDER BY u.full_name ASC
     LIMIT $2 OFFSET $3`,
    [caregiverId, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total
     FROM patient_links
     WHERE linked_user_id = $1 AND revoked_at IS NULL`,
    [caregiverId]
  );

  return { rows, total: countRows[0]?.total ?? 0 };
}

/**
 * Shared helper used by alerts, doctor, and cron notifications to get active Caregivers/Doctors.
 */
export async function listActiveLinkedUsersByRole(patientId, role, client = pool) {
  const { rows } = await client.query(
    `SELECT pl.linked_user_id AS user_id, u.full_name, u.phone, u.language, u.role
     FROM patient_links pl
     JOIN users u ON u.id = pl.linked_user_id
     WHERE pl.patient_id = $1
       AND pl.linked_role = $2
       AND pl.revoked_at IS NULL`,
    [patientId, role]
  );
  return rows;
}
