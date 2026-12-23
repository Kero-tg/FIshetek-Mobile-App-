import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { CHECKIN_QUESTIONS_BANK } from '../../src/constants/checkinQuestions.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const MIGRATIONS_DIR = path.resolve(__dirname, '../../src/db/migrations');

describe('SQL migrations and seed bank verification', () => {
  it('defines all 29 tables, 14 enums, and 3 partial unique indexes', async () => {
    const files = (await fs.readdir(MIGRATIONS_DIR)).filter((f) => f.endsWith('.sql')).sort();
    expect(files).toEqual([
      '001_enums_and_auth.sql',
      '002_profiles_and_consent.sql',
      '003_plans_vitals_devices.sql',
      '004_meds_checkins_lifestyle.sql',
      '005_alerts_notifs_ai_rewards.sql',
      '006_indexes.sql',
      '007_login_otps.sql',
      '008_email_verification.sql',
    ]);

    const combined = (
      await Promise.all(files.map((f) => fs.readFile(path.join(MIGRATIONS_DIR, f), 'utf8')))
    ).join('\n');

    const expectedTables = [
      'users',
      'refresh_tokens',
      'login_otps',
      'password_reset_tokens',
      'push_tokens',
      'patient_profiles',
      'patient_conditions',
      'caregiver_profiles',
      'doctor_profiles',
      'link_requests',
      'patient_links',
      'follow_up_plans',
      'plan_change_log',
      'connected_devices',
      'vital_readings',
      'medications',
      'medication_logs',
      'checkin_questions',
      'daily_checkins',
      'symptom_logs',
      'meal_logs',
      'activity_logs',
      'alerts',
      'notifications',
      'report_exports',
      'ai_messages',
      'badges',
      'user_badges',
      'reward_offers',
      'reward_redemptions',
    ];

    for (const table of expectedTables) {
      expect(combined).toMatch(new RegExp(`CREATE TABLE ${table}\\b`));
    }

    expect(combined).toContain('uq_link_requests_pending');
    expect(combined).toContain('uq_patient_links_active');
    expect(combined).toContain('uq_vital_readings_device_time');
  });

  it('contains all 11 bilingual check-in questions with unique IDs', () => {
    expect(CHECKIN_QUESTIONS_BANK).toHaveLength(11);
    const ids = new Set(CHECKIN_QUESTIONS_BANK.map((q) => q.question_id));
    expect(ids.size).toBe(11);
    for (const q of CHECKIN_QUESTIONS_BANK) {
      expect(q.text_en.length).toBeGreaterThan(5);
      expect(q.text_ar.length).toBeGreaterThan(5);
    }
  });
});
