import { pool } from '../../src/db/pool.js';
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
    password_reset_tokens,
    refresh_tokens,
    users
  RESTART IDENTITY CASCADE;
`;

/**
 * Ensures migrations are applied on the test DB, truncates transactional tables,
 * and re-runs idempotent seed data (checkin_questions, badges, reward_offers).
 */
export async function resetTestDatabase() {
  await runMigrations(pool);
  await pool.query(TRUNCATE_SQL);
  await runSeed(pool);
}
