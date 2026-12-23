import { pool } from '../../db/pool.js';

export async function getPatientConditions(patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT condition_name FROM patient_conditions WHERE patient_id = $1`,
    [patientId]
  );
  return rows.map((r) => r.condition_name);
}

/**
 * Fetches deduplicated questions from checkin_questions intersecting patient's conditions.
 */
export async function getQuestionsForConditions(conditions, language = 'en', client = pool) {
  const tags = ['ALL', ...conditions];
  const { rows } = await client.query(
    `SELECT
       question_id,
       applies_to,
       options_json AS options,
       red_flag_answer,
       CASE WHEN $2 = 'ar' THEN text_ar ELSE text_en END AS text
     FROM checkin_questions
     WHERE applies_to ?| $1::text[]
     ORDER BY display_order ASC`,
    [tags, language]
  );
  return rows;
}

export async function getRedFlagDefinitions(questionIds, client = pool) {
  if (!questionIds || questionIds.length === 0) return [];
  const { rows } = await client.query(
    `SELECT question_id, red_flag_answer, text_en
     FROM checkin_questions
     WHERE question_id = ANY($1::varchar[])`,
    [questionIds]
  );
  return rows;
}

export async function insertDailyCheckin(
  { patient_id, feeling, answers_json, note = null, checkin_date },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO daily_checkins (patient_id, feeling, answers_json, note, checkin_date)
     VALUES ($1, $2, $3::jsonb, $4, $5)
     RETURNING *`,
    [patient_id, feeling, JSON.stringify(answers_json), note, checkin_date]
  );
  return rows[0];
}

export async function listDailyCheckins(patientId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM daily_checkins
     WHERE patient_id = $1
     ORDER BY checkin_date DESC, created_at DESC
     LIMIT $2 OFFSET $3`,
    [patientId, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM daily_checkins WHERE patient_id = $1`,
    [patientId]
  );
  return { rows, total: countRows[0]?.total ?? 0 };
}
