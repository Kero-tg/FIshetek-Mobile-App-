import { pool } from '../../db/pool.js';

export async function findById(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT id, email, role, full_name, phone, language, timezone
     FROM users WHERE id = $1 LIMIT 1`,
    [userId]
  );
  return rows[0] || null;
}

export async function hasAnyRoleProfile(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT (
       EXISTS(SELECT 1 FROM patient_profiles WHERE user_id = $1) OR
       EXISTS(SELECT 1 FROM caregiver_profiles WHERE user_id = $1) OR
       EXISTS(SELECT 1 FROM doctor_profiles WHERE user_id = $1)
     ) AS has_profile`,
    [userId]
  );
  return Boolean(rows[0]?.has_profile);
}

export async function updateUserRole(userId, role, client = pool) {
  const { rows } = await client.query(
    `UPDATE users SET role = $1, updated_at = NOW()
     WHERE id = $2
     RETURNING id, role`,
    [role, userId]
  );
  return rows[0] || null;
}

export async function updatePreferences(userId, { language, timezone }, client = pool) {
  const { rows } = await client.query(
    `UPDATE users
     SET language = COALESCE($1, language),
         timezone = COALESCE($2, timezone),
         updated_at = NOW()
     WHERE id = $3
     RETURNING id, language, timezone`,
    [language ?? null, timezone ?? null, userId]
  );
  return rows[0] || null;
}

export async function upsertPushToken({ user_id, fcm_token, platform }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO push_tokens (user_id, fcm_token, platform, updated_at)
     VALUES ($1, $2, $3, NOW())
     ON CONFLICT (fcm_token) DO UPDATE SET
       user_id = EXCLUDED.user_id,
       platform = EXCLUDED.platform,
       updated_at = NOW()
     RETURNING id, user_id, fcm_token, platform, updated_at`,
    [user_id, fcm_token, platform]
  );
  return rows[0];
}

export async function deletePushToken({ user_id, fcm_token }, client = pool) {
  const { rowCount } = await client.query(
    `DELETE FROM push_tokens WHERE user_id = $1 AND fcm_token = $2`,
    [user_id, fcm_token]
  );
  return rowCount > 0;
}
