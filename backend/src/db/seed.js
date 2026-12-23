import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool, closePool } from './pool.js';
import { CHECKIN_QUESTIONS_BANK } from '../constants/checkinQuestions.js';

const SEED_BADGES = [
  {
    code: 'STREAK_7',
    title: '7-Day Streak',
    subtitle: 'Logged readings 7 days in a row',
    criteria_json: { type: 'streak_days', target: 7 },
  },
  {
    code: 'TARGET_MASTER',
    title: 'Target Master',
    subtitle: '5 consecutive in-target readings',
    criteria_json: { type: 'consecutive_in_target', target: 5 },
  },
  {
    code: 'CHECKIN_PRO',
    title: 'Check-in Pro',
    subtitle: 'Completed daily check-in',
    criteria_json: { type: 'checkins_count', target: 1 },
  },
  {
    code: 'ACTIVITY_HERO',
    title: 'Activity Hero',
    subtitle: '150 min weekly exercise',
    criteria_json: { type: 'weekly_activity_min', target: 150 },
  },
];

const SEED_REWARD_OFFERS = [
  {
    id: '11111111-1111-4111-8111-111111111101',
    title: '20% Off Glucose Test Strips',
    partner_name: 'El-Ezaby Pharmacy',
    points_cost: 500,
    is_active: true,
  },
  {
    id: '11111111-1111-4111-8111-111111111102',
    title: 'Healthy Meal Box Voucher',
    partner_name: 'NutriFresh Kitchen',
    points_cost: 750,
    is_active: true,
  },
  {
    id: '11111111-1111-4111-8111-111111111103',
    title: 'HbA1c & Lipid Panel Lab Discount',
    partner_name: 'Al-Mokhtabar Labs',
    points_cost: 1000,
    is_active: true,
  },
];

/**
 * Idempotently seeds shared check-in questions, badges, and reward offers.
 * @param {import('pg').Pool} [targetPool]
 */
export async function runSeed(targetPool = pool) {
  const client = await targetPool.connect();
  try {
    await client.query('BEGIN');

    for (const q of CHECKIN_QUESTIONS_BANK) {
      await client.query(
        `INSERT INTO checkin_questions (
          question_id, applies_to, options_json, red_flag_answer, text_en, text_ar, display_order
        ) VALUES ($1, $2::jsonb, $3::jsonb, $4, $5, $6, $7)
        ON CONFLICT (question_id) DO UPDATE SET
          applies_to = EXCLUDED.applies_to,
          options_json = EXCLUDED.options_json,
          red_flag_answer = EXCLUDED.red_flag_answer,
          text_en = EXCLUDED.text_en,
          text_ar = EXCLUDED.text_ar,
          display_order = EXCLUDED.display_order`,
        [
          q.question_id,
          JSON.stringify(q.applies_to),
          JSON.stringify(q.options_json),
          q.red_flag_answer,
          q.text_en,
          q.text_ar,
          q.display_order,
        ]
      );
    }

    for (const b of SEED_BADGES) {
      await client.query(
        `INSERT INTO badges (code, title, subtitle, criteria_json)
         VALUES ($1, $2, $3, $4::jsonb)
         ON CONFLICT (code) DO UPDATE SET
           title = EXCLUDED.title,
           subtitle = EXCLUDED.subtitle,
           criteria_json = EXCLUDED.criteria_json`,
        [b.code, b.title, b.subtitle, JSON.stringify(b.criteria_json)]
      );
    }

    for (const offer of SEED_REWARD_OFFERS) {
      await client.query(
        `INSERT INTO reward_offers (id, title, partner_name, points_cost, is_active)
         VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (id) DO UPDATE SET
           title = EXCLUDED.title,
           partner_name = EXCLUDED.partner_name,
           points_cost = EXCLUDED.points_cost,
           is_active = EXCLUDED.is_active`,
        [offer.id, offer.title, offer.partner_name, offer.points_cost, offer.is_active]
      );
    }

    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

const isCliEntry = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isCliEntry) {
  runSeed()
    .then(() => {
      console.info('Seed completed successfully.');
      return closePool();
    })
    .catch(async (err) => {
      console.error('Seed failed:', err);
      await closePool();
      process.exit(1);
    });
}
