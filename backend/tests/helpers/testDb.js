import { env } from '../../src/config/env.js';
import { closePool, pool } from '../../src/db/pool.js';
import { runMigrations } from '../../src/db/migrate.js';
import { runSeed } from '../../src/db/seed.js';

const TRUNCATE_SQL = `
  TRUNCATE TABLE
    reward_redemptions,
    user_badges,
    ai_messages,
    report_exports,
    notifications,
    alerts,
    activity_logs,
    meal_logs,
    symptom_logs,
    daily_checkins,
    medication_logs,
    medications,
    vital_readings,
    connected_devices,
    plan_change_log,
    follow_up_plans,
    patient_links,
    link_requests,
    patient_conditions,
    doctor_profiles,
    caregiver_profiles,
    patient_profiles,
    push_tokens,
    login_otps,
    password_reset_tokens,
    refresh_tokens,
    users
  RESTART IDENTITY CASCADE;
`;

function assertTestEnvironment() {
  if (env.NODE_ENV !== 'test') {
    throw new Error('Refusing to truncate database outside NODE_ENV=test');
  }
}

export async function ensureTestDbReady() {
  assertTestEnvironment();
  await runMigrations(pool);
  await runSeed(pool);
}

export async function clearTransactionalTables() {
  assertTestEnvironment();
  await pool.query(TRUNCATE_SQL);
}

export async function resetTestDatabase() {
  await ensureTestDbReady();
  await clearTransactionalTables();
}

export { closePool, pool };
