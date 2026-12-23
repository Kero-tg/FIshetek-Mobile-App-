import { pool } from '../../db/pool.js';

/**
 * Finds a user record by normalized email (includes password_hash for login verification).
 * @param {string} email
 * @param {import('pg').Pool | import('pg').PoolClient} [client]
 */
export async function findUserByEmail(email, client = pool) {
  const { rows } = await client.query(
    `SELECT id, email, password_hash, google_id, role, full_name, phone, language, timezone, email_verified_at
     FROM users
     WHERE email = $1
     LIMIT 1`,
    [email.toLowerCase().trim()]
  );
  return rows[0] || null;
}

/**
 * Finds a user by Google subject ID or email.
 * @param {string} googleId
 * @param {string} email
 * @param {import('pg').Pool | import('pg').PoolClient} [client]
 */
export async function findUserByGoogleOrEmail(googleId, email, client = pool) {
  const { rows } = await client.query(
    `SELECT id, email, password_hash, google_id, role, full_name, phone, language, timezone, email_verified_at
     FROM users
     WHERE google_id = $1 OR email = $2
     LIMIT 1`,
    [googleId, email.toLowerCase().trim()]
  );
  return rows[0] || null;
}

/**
 * Inserts a new user account.
 */
export async function createUser(
  {
    email,
    password_hash = null,
    google_id = null,
    full_name,
    language = 'en',
    timezone = 'Africa/Cairo',
    email_verified_at = null,
  },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO users (email, password_hash, google_id, full_name, language, timezone, email_verified_at)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING id, email, role, full_name, phone, language, timezone, email_verified_at, created_at`,
    [
      email.toLowerCase().trim(),
      password_hash,
      google_id,
      full_name.trim(),
      language,
      timezone,
      email_verified_at,
    ]
  );
  return rows[0];
}

export async function updatePendingUnverifiedUser(
  { userId, full_name, password_hash },
  client = pool
) {
  const { rows } = await client.query(
    `UPDATE users
     SET full_name = $1, password_hash = $2, updated_at = NOW()
     WHERE id = $3 AND email_verified_at IS NULL AND google_id IS NULL
     RETURNING id, email, role, full_name, phone, language, timezone, email_verified_at`,
    [full_name.trim(), password_hash, userId]
  );
  return rows[0] || null;
}

export async function markEmailVerified(userId, client = pool) {
  const { rows } = await client.query(
    `UPDATE users
     SET email_verified_at = COALESCE(email_verified_at, NOW()), updated_at = NOW()
     WHERE id = $1
     RETURNING id, email, role, full_name, phone, language, timezone, email_verified_at`,
    [userId]
  );
  return rows[0] || null;
}

export async function attachGoogleId(userId, googleId, client = pool) {
  const { rows } = await client.query(
    `UPDATE users
     SET google_id = $1,
         email_verified_at = COALESCE(email_verified_at, NOW()),
         updated_at = NOW()
     WHERE id = $2
     RETURNING id, email, role, full_name, phone, language, timezone, email_verified_at`,
    [googleId, userId]
  );
  return rows[0] || null;
}

export async function insertRefreshToken({ user_id, token_hash, expires_at }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
     VALUES ($1, $2, $3)
     RETURNING id, user_id, expires_at`,
    [user_id, token_hash, expires_at]
  );
  return rows[0];
}

export async function findActiveRefreshToken(tokenHash, client = pool) {
  const { rows } = await client.query(
    `SELECT rt.id, rt.user_id, rt.expires_at,
            u.email, u.role, u.full_name, u.phone, u.language, u.timezone
     FROM refresh_tokens rt
     JOIN users u ON u.id = rt.user_id
     WHERE rt.token_hash = $1
       AND rt.revoked_at IS NULL
       AND rt.expires_at > NOW()
     LIMIT 1`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function revokeRefreshTokenByHash(tokenHash, client = pool) {
  const { rowCount } = await client.query(
    `UPDATE refresh_tokens
     SET revoked_at = NOW()
     WHERE token_hash = $1 AND revoked_at IS NULL`,
    [tokenHash]
  );
  return rowCount > 0;
}

export async function revokeAllUserRefreshTokens(userId, client = pool) {
  await client.query(
    `UPDATE refresh_tokens
     SET revoked_at = NOW()
     WHERE user_id = $1 AND revoked_at IS NULL`,
    [userId]
  );
}

export async function invalidatePendingLoginOtps(userId, client = pool) {
  await client.query(
    `UPDATE login_otps
     SET used_at = NOW()
     WHERE user_id = $1 AND used_at IS NULL`,
    [userId]
  );
}

export async function insertLoginOtp({ user_id, token_hash, expires_at }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO login_otps (user_id, token_hash, expires_at)
     VALUES ($1, $2, $3)
     RETURNING id`,
    [user_id, token_hash, expires_at]
  );
  return rows[0];
}

export async function findValidLoginOtp(userId, tokenHash, client = pool) {
  const { rows } = await client.query(
    `SELECT id, user_id
     FROM login_otps
     WHERE user_id = $1
       AND token_hash = $2
       AND used_at IS NULL
       AND expires_at > NOW()
     ORDER BY created_at DESC
     LIMIT 1
     FOR UPDATE`,
    [userId, tokenHash]
  );
  return rows[0] || null;
}

export async function markLoginOtpUsed(id, client = pool) {
  await client.query(
    `UPDATE login_otps SET used_at = NOW() WHERE id = $1`,
    [id]
  );
}

export async function insertPasswordResetToken({ user_id, token_hash, expires_at }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO password_reset_tokens (user_id, token_hash, expires_at)
     VALUES ($1, $2, $3)
     RETURNING id`,
    [user_id, token_hash, expires_at]
  );
  return rows[0];
}

export async function findValidPasswordResetToken(userId, tokenHash, client = pool) {
  const { rows } = await client.query(
    `SELECT id, user_id
     FROM password_reset_tokens
     WHERE user_id = $1
       AND token_hash = $2
       AND used_at IS NULL
       AND expires_at > NOW()
     ORDER BY created_at DESC
     LIMIT 1`,
    [userId, tokenHash]
  );
  return rows[0] || null;
}

export async function markPasswordResetTokenUsed(id, client = pool) {
  await client.query(
    `UPDATE password_reset_tokens SET used_at = NOW() WHERE id = $1`,
    [id]
  );
}

export async function updateUserPassword(userId, passwordHash, client = pool) {
  await client.query(
    `UPDATE users SET password_hash = $1, updated_at = NOW() WHERE id = $2`,
    [passwordHash, userId]
  );
}

/**
 * Fetches full /auth/me state including role profile completeness, conditions, and unread count.
 */
export async function getAuthMeSummary(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT
       u.id, u.email, u.role, u.full_name, u.phone, u.language, u.timezone,
       pp.share_code, pp.diabetes_type,
       (pp.user_id IS NOT NULL) AS has_patient_profile,
       (cp.user_id IS NOT NULL) AS has_caregiver_profile,
       (dp.user_id IS NOT NULL) AS has_doctor_profile,
       COALESCE(
         (SELECT array_agg(pc.condition_name ORDER BY pc.condition_name)
          FROM patient_conditions pc WHERE pc.patient_id = u.id),
         ARRAY[]::condition_name[]
       ) AS conditions,
       (SELECT COUNT(*)::int FROM notifications n WHERE n.user_id = u.id AND n.is_read = FALSE) AS unread_count
     FROM users u
     LEFT JOIN patient_profiles pp ON pp.user_id = u.id
     LEFT JOIN caregiver_profiles cp ON cp.user_id = u.id
     LEFT JOIN doctor_profiles dp ON dp.user_id = u.id
     WHERE u.id = $1
     LIMIT 1`,
    [userId]
  );
  return rows[0] || null;
}
