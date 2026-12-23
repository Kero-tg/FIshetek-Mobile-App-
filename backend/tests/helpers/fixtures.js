import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { env } from '../../src/config/env.js';
import { DEFAULT_PERMISSIONS, ROLES } from '../../src/constants/enums.js';
import { pool } from '../../src/db/pool.js';
import { generateShareCode } from '../../src/utils/shareCode.js';

/**
 * Signs a valid access JWT for integration test users.
 * @param {{ id: string, role: string | null }} user
 */
export function signTestAccessToken(user) {
  return jwt.sign(
    { sub: user.id, role: user.role },
    env.JWT_ACCESS_SECRET,
    { expiresIn: '15m' }
  );
}

export async function createTestUser({
  email,
  full_name = 'Test User',
  role = null,
  language = 'en',
  timezone = 'Africa/Cairo',
  phone = null,
  password = 'Password123!',
}) {
  const hash = await bcrypt.hash(password, 4);
  const { rows } = await pool.query(
    `INSERT INTO users (email, password_hash, role, full_name, phone, language, timezone)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING id, email, role, full_name, phone, language, timezone`,
    [email.toLowerCase(), hash, role, full_name, phone, language, timezone]
  );
  const user = rows[0];
  return { user, token: signTestAccessToken(user) };
}

export async function createTestPatient(overrides = {}) {
  const { user, token } = await createTestUser({
    email: overrides.email || `patient-${Date.now()}@test.local`,
    full_name: overrides.full_name || 'Ahmed Ali',
    role: ROLES.PATIENT,
    language: overrides.language || 'en',
    timezone: overrides.timezone || 'Africa/Cairo',
    phone: overrides.phone || '+201000000001',
  });

  const shareCode = overrides.share_code || generateShareCode();
  await pool.query(
    `INSERT INTO patient_profiles (
       user_id, dob, gender, height_cm, weight_kg, share_code, diabetes_type,
       pef_personal_best, points, streak_days, emergency_alerts_auto_share
     ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)`,
    [
      user.id,
      overrides.dob || '1990-05-14',
      overrides.gender ?? 'Male',
      overrides.height_cm ?? 175,
      overrides.weight_kg ?? 76,
      shareCode,
      overrides.diabetes_type ?? 'Type 2',
      overrides.pef_personal_best ?? null,
      overrides.points ?? 0,
      overrides.streak_days ?? 0,
      overrides.emergency_alerts_auto_share ?? true,
    ]
  );

  const conditions = overrides.conditions || ['Diabetes'];
  for (const cond of conditions) {
    await pool.query(
      `INSERT INTO patient_conditions (patient_id, condition_name) VALUES ($1, $2)`,
      [user.id, cond]
    );
  }

  return { user, token, share_code: shareCode };
}

export async function createTestCaregiver(overrides = {}) {
  const { user, token } = await createTestUser({
    email: overrides.email || `caregiver-${Date.now()}@test.local`,
    full_name: overrides.full_name || 'Mona Ali',
    role: ROLES.CAREGIVER,
    phone: overrides.phone || '+201000000002',
  });
  await pool.query(
    `INSERT INTO caregiver_profiles (user_id, relationship) VALUES ($1, $2)`,
    [user.id, overrides.relationship || 'Sister']
  );
  return { user, token };
}

export async function createTestDoctor(overrides = {}) {
  const { user, token } = await createTestUser({
    email: overrides.email || `doctor-${Date.now()}@test.local`,
    full_name: overrides.full_name || 'Dr. Sara Mahmoud',
    role: ROLES.DOCTOR,
    phone: overrides.phone || '+201000000003',
  });
  await pool.query(
    `INSERT INTO doctor_profiles (user_id, specialty_clinic, license_number)
     VALUES ($1, $2, $3)`,
    [
      user.id,
      overrides.specialty_clinic || 'Endocrinology',
      overrides.license_number || 'EGY-MED-10001',
    ]
  );
  return { user, token };
}

export async function createActiveLink({
  patientId,
  linkedUserId,
  linkedRole,
  permissions = DEFAULT_PERMISSIONS,
  revokedAt = null,
}) {
  const { rows } = await pool.query(
    `INSERT INTO patient_links (patient_id, linked_user_id, linked_role, permissions_json, revoked_at)
     VALUES ($1, $2, $3, $4::jsonb, $5)
     RETURNING *`,
    [patientId, linkedUserId, linkedRole, JSON.stringify(permissions), revokedAt]
  );
  return rows[0];
}
