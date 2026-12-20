import { pool } from '../../db/pool.js';

export async function listDoctorPatients(doctorId, { search = '', limit, offset }, client = pool) {
  const params = [doctorId];
  let searchSql = '';
  if (search.trim()) {
    params.push(`%${search.trim()}%`);
    searchSql = `AND u.full_name ILIKE $${params.length}`;
  }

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
       (
         SELECT vr.value_primary FROM vital_readings vr
         WHERE vr.patient_id = pp.user_id AND vr.vital_type = 'glucose'
         ORDER BY vr.recorded_at DESC LIMIT 1
       ) AS latest_glucose,
       COALESCE((
         SELECT CASE
           WHEN COUNT(*) FILTER (WHERE ml.status IN ('taken', 'missed') OR (ml.status = 'scheduled' AND ml.scheduled_at <= NOW())) = 0 THEN 100
           ELSE ROUND(
             (COUNT(*) FILTER (WHERE ml.status = 'taken')::numeric /
              COUNT(*) FILTER (WHERE ml.status IN ('taken', 'missed') OR (ml.status = 'scheduled' AND ml.scheduled_at <= NOW()))::numeric) * 100
           )::int
         END
         FROM medication_logs ml
         WHERE ml.patient_id = pp.user_id
           AND ml.scheduled_at >= NOW() - INTERVAL '7 days'
           AND ml.scheduled_at <= NOW()
       ), 100) AS adherence_percent,
       (
         EXISTS (
           SELECT 1 FROM alerts a
           WHERE a.patient_id = pp.user_id
             AND a.severity = 'Critical'
             AND (a.patient_acknowledged_at IS NULL OR a.created_at >= NOW() - INTERVAL '24 hours')
         )
       ) AS has_critical_flag
     FROM patient_links pl
     JOIN patient_profiles pp ON pp.user_id = pl.patient_id
     JOIN users u ON u.id = pp.user_id
     WHERE pl.linked_user_id = $1
       AND pl.linked_role = 'Doctor'
       AND pl.revoked_at IS NULL
       ${searchSql}
     ORDER BY u.full_name ASC
     LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total
     FROM patient_links pl
     JOIN users u ON u.id = pl.patient_id
     WHERE pl.linked_user_id = $1
       AND pl.linked_role = 'Doctor'
       AND pl.revoked_at IS NULL
       ${searchSql}`,
    params
  );

  const mapped = rows.map((r) => ({
    id: r.id,
    name: r.name,
    age: r.age,
    conditions: r.conditions,
    latest_glucose: r.latest_glucose !== null ? Number(r.latest_glucose) : null,
    adherence_percent: r.adherence_percent,
    status:
      r.has_critical_flag || r.adherence_percent < 70
        ? 'Needs attention'
        : 'Stable',
  }));

  return { rows: mapped, total: countRows[0]?.total ?? 0 };
}

export async function getFollowUpPlanWithDoctor(patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT fp.*, du.full_name AS doctor_name
     FROM follow_up_plans fp
     LEFT JOIN users du ON du.id = fp.doctor_id
     WHERE fp.patient_id = $1
     LIMIT 1`,
    [patientId]
  );
  return rows[0] || null;
}

export async function getPatientConditionsAndTimezone(patientId, client = pool) {
  const { rows: userRows } = await client.query(
    `SELECT u.id, u.full_name, u.timezone
     FROM users u
     JOIN patient_profiles pp ON pp.user_id = u.id
     WHERE u.id = $1 LIMIT 1`,
    [patientId]
  );
  if (!userRows[0]) return null;

  const { rows: condRows } = await client.query(
    `SELECT condition_name FROM patient_conditions WHERE patient_id = $1`,
    [patientId]
  );
  return {
    patient: userRows[0],
    conditions: condRows.map((c) => c.condition_name),
  };
}

export async function upsertFollowUpPlan(patientId, doctorId, fields, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO follow_up_plans (
       patient_id, doctor_id,
       glucose_high, glucose_critical_low, glucose_low, tir_high,
       bp_systolic_high, bp_diastolic_high, bp_systolic_low, bp_diastolic_low,
       spo2_critical_low, pef_yellow_percent, pef_red_percent,
       hf_weight_gain_24h_kg, hf_weight_gain_7d_kg, fluid_limit_liters,
       checkin_required, notify_caregiver, plan_notes, follow_up_tasks, updated_at
     ) VALUES (
       $1, $2,
       $3, $4, $5, $6,
       $7, $8, $9, $10,
       $11, $12, $13,
       $14, $15, $16,
       COALESCE($17, TRUE), COALESCE($18, TRUE), $19, COALESCE($20::jsonb, '[]'::jsonb), NOW()
     )
     ON CONFLICT (patient_id) DO UPDATE SET
       doctor_id = EXCLUDED.doctor_id,
       glucose_high = COALESCE($3, follow_up_plans.glucose_high),
       glucose_critical_low = COALESCE($4, follow_up_plans.glucose_critical_low),
       glucose_low = COALESCE($5, follow_up_plans.glucose_low),
       tir_high = COALESCE($6, follow_up_plans.tir_high),
       bp_systolic_high = COALESCE($7, follow_up_plans.bp_systolic_high),
       bp_diastolic_high = COALESCE($8, follow_up_plans.bp_diastolic_high),
       bp_systolic_low = COALESCE($9, follow_up_plans.bp_systolic_low),
       bp_diastolic_low = COALESCE($10, follow_up_plans.bp_diastolic_low),
       spo2_critical_low = COALESCE($11, follow_up_plans.spo2_critical_low),
       pef_yellow_percent = COALESCE($12, follow_up_plans.pef_yellow_percent),
       pef_red_percent = COALESCE($13, follow_up_plans.pef_red_percent),
       hf_weight_gain_24h_kg = COALESCE($14, follow_up_plans.hf_weight_gain_24h_kg),
       hf_weight_gain_7d_kg = COALESCE($15, follow_up_plans.hf_weight_gain_7d_kg),
       fluid_limit_liters = CASE WHEN $21::boolean THEN $16 ELSE follow_up_plans.fluid_limit_liters END,
       checkin_required = COALESCE($17, follow_up_plans.checkin_required),
       notify_caregiver = COALESCE($18, follow_up_plans.notify_caregiver),
       plan_notes = CASE WHEN $22::boolean THEN $19 ELSE follow_up_plans.plan_notes END,
       follow_up_tasks = COALESCE($20::jsonb, follow_up_plans.follow_up_tasks),
       updated_at = NOW()
     RETURNING *`,
    [
      patientId,
      doctorId,
      fields.thresholds?.glucose_high ?? null,
      fields.thresholds?.glucose_critical_low ?? null,
      fields.thresholds?.glucose_low ?? null,
      fields.thresholds?.tir_high ?? null,
      fields.thresholds?.bp_systolic_high ?? null,
      fields.thresholds?.bp_diastolic_high ?? null,
      fields.thresholds?.bp_systolic_low ?? null,
      fields.thresholds?.bp_diastolic_low ?? null,
      fields.thresholds?.spo2_critical_low ?? null,
      fields.thresholds?.pef_yellow_percent ?? null,
      fields.thresholds?.pef_red_percent ?? null,
      fields.thresholds?.hf_weight_gain_24h_kg ?? null,
      fields.thresholds?.hf_weight_gain_7d_kg ?? null,
      fields.fluid_limit_liters ?? null,
      fields.checkin_required ?? null,
      fields.notify_caregiver ?? null,
      fields.plan_notes ?? null,
      fields.follow_up_tasks ? JSON.stringify(fields.follow_up_tasks) : null,
      fields.fluid_limit_liters !== undefined,
      fields.plan_notes !== undefined,
    ]
  );
  return rows[0];
}

export async function insertPlanChangeLog(
  { patient_id, doctor_id, entity, entity_id, changes_json },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO plan_change_log (patient_id, doctor_id, entity, entity_id, changes_json)
     VALUES ($1, $2, $3, $4, $5::jsonb)
     RETURNING id, created_at`,
    [patient_id, doctor_id, entity, entity_id, JSON.stringify(changes_json)]
  );
  return rows[0];
}
