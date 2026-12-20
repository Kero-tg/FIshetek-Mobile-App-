import { pool } from '../../db/pool.js';

export async function insertMedication(
  {
    patient_id,
    name,
    dose,
    form,
    repeat_rule,
    times_json,
    reminder_enabled = true,
    last_modified_by = null,
    last_modified_at = null,
  },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO medications (
       patient_id, name, dose, form, repeat_rule, times_json,
       reminder_enabled, last_modified_by, last_modified_at
     ) VALUES ($1, $2, $3, $4, $5, $6::jsonb, $7, $8, $9)
     RETURNING *`,
    [
      patient_id,
      name.trim(),
      dose.trim(),
      form.trim(),
      repeat_rule.trim(),
      JSON.stringify(times_json),
      reminder_enabled,
      last_modified_by,
      last_modified_at,
    ]
  );
  return rows[0];
}

export async function findMedicationByIdForPatient(medId, patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM medications
     WHERE id = $1 AND patient_id = $2 AND is_active = TRUE
     LIMIT 1`,
    [medId, patientId]
  );
  return rows[0] || null;
}

export async function getPatientTimezone(patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT timezone FROM users WHERE id = $1 LIMIT 1`,
    [patientId]
  );
  return rows[0]?.timezone || 'Africa/Cairo';
}

export async function findTodayLatestDoseLog(medicationId, patientId, dayStartUtc, dayEndUtc, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM medication_logs
     WHERE medication_id = $1 AND patient_id = $2
       AND scheduled_at >= $3 AND scheduled_at < $4
     ORDER BY scheduled_at DESC
     LIMIT 1`,
    [medicationId, patientId, dayStartUtc, dayEndUtc]
  );
  return rows[0] || null;
}

export async function updateMedicationByDoctor(medId, patientId, patch, doctorId, client = pool) {
  const { rows } = await client.query(
    `UPDATE medications
     SET name = COALESCE($3, name),
         dose = COALESCE($4, dose),
         form = COALESCE($5, form),
         repeat_rule = COALESCE($6, repeat_rule),
         times_json = COALESCE($7::jsonb, times_json),
         reminder_enabled = COALESCE($8, reminder_enabled),
         is_active = COALESCE($9, is_active),
         last_modified_by = $10,
         last_modified_at = NOW()
     WHERE id = $1 AND patient_id = $2
     RETURNING *`,
    [
      medId,
      patientId,
      patch.name?.trim() ?? null,
      patch.dose?.trim() ?? null,
      patch.form?.trim() ?? null,
      patch.repeat_rule?.trim() ?? null,
      patch.times_json ? JSON.stringify(patch.times_json) : null,
      patch.reminder_enabled ?? null,
      patch.is_active ?? null,
      doctorId,
    ]
  );
  return rows[0] || null;
}

export async function deactivateMedication(medId, patientId, client = pool) {
  const { rows } = await client.query(
    `UPDATE medications
     SET is_active = FALSE, last_modified_by = $2, last_modified_at = NOW()
     WHERE id = $1 AND patient_id = $2 AND is_active = TRUE
     RETURNING id`,
    [medId, patientId]
  );
  return rows[0] || null;
}

export async function insertScheduledLogsBulk(medicationId, patientId, scheduledDates, client = pool) {
  const inserted = [];
  for (const dt of scheduledDates) {
    const { rows } = await client.query(
      `INSERT INTO medication_logs (medication_id, patient_id, scheduled_at, status)
       VALUES ($1, $2, $3, 'scheduled')
       ON CONFLICT (medication_id, scheduled_at) DO NOTHING
       RETURNING *`,
      [medicationId, patientId, dt]
    );
    if (rows[0]) inserted.push(rows[0]);
  }
  return inserted;
}

export async function deleteFutureScheduledLogs(medicationId, client = pool) {
  await client.query(
    `DELETE FROM medication_logs
     WHERE medication_id = $1
       AND status = 'scheduled'
       AND scheduled_at > NOW()`,
    [medicationId]
  );
}

export async function listActiveMedicationsWithDayLogs(
  patientId,
  dayStartUtc,
  dayEndUtc,
  client = pool
) {
  const { rows: meds } = await client.query(
    `SELECT * FROM medications
     WHERE patient_id = $1 AND is_active = TRUE
     ORDER BY created_at ASC`,
    [patientId]
  );
  if (meds.length === 0) return [];

  const { rows: logs } = await client.query(
    `SELECT * FROM medication_logs
     WHERE patient_id = $1
       AND scheduled_at >= $2
       AND scheduled_at < $3
     ORDER BY scheduled_at ASC`,
    [patientId, dayStartUtc, dayEndUtc]
  );

  const logsByMed = new Map();
  for (const l of logs) {
    if (!logsByMed.has(l.medication_id)) logsByMed.set(l.medication_id, []);
    logsByMed.get(l.medication_id).push(l);
  }

  return meds.map((m) => ({
    ...m,
    today_logs: logsByMed.get(m.id) || [],
  }));
}

export async function findDoseLogForUpdate(medicationId, patientId, scheduledAt, client = pool) {
  if (scheduledAt) {
    const { rows } = await client.query(
      `SELECT * FROM medication_logs
       WHERE medication_id = $1 AND patient_id = $2 AND scheduled_at = $3
       LIMIT 1`,
      [medicationId, patientId, scheduledAt]
    );
    return rows[0] || null;
  }

  const { rows } = await client.query(
    `SELECT * FROM medication_logs
     WHERE medication_id = $1 AND patient_id = $2
       AND status IN ('scheduled', 'missed')
     ORDER BY ABS(EXTRACT(EPOCH FROM (scheduled_at - NOW()))) ASC
     LIMIT 1`,
    [medicationId, patientId]
  );
  return rows[0] || null;
}

/**
 * Transitions a scheduled/missed log to taken. Returns null if already taken (idempotent point guard).
 */
export async function markDoseLogTakenIfNotTaken(logId, client = pool) {
  const { rows } = await client.query(
    `UPDATE medication_logs
     SET status = 'taken', taken_at = NOW()
     WHERE id = $1 AND status <> 'taken'
     RETURNING *`,
    [logId]
  );
  return rows[0] || null;
}

export async function findDoseLogById(logId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM medication_logs WHERE id = $1 LIMIT 1`,
    [logId]
  );
  return rows[0] || null;
}

export async function insertAdHocTakenLog(medicationId, patientId, scheduledAt = new Date(), client = pool) {
  const { rows } = await client.query(
    `INSERT INTO medication_logs (medication_id, patient_id, scheduled_at, status, taken_at)
     VALUES ($1, $2, $3, 'taken', NOW())
     ON CONFLICT (medication_id, scheduled_at) DO NOTHING
     RETURNING *`,
    [medicationId, patientId, scheduledAt]
  );
  return rows[0] || null;
}

export async function calculateAdherencePercent(patientId, days = 7, client = pool) {
  const { rows } = await client.query(
    `SELECT
       COUNT(*) FILTER (WHERE status = 'taken')::int AS taken_count,
       COUNT(*) FILTER (
         WHERE status IN ('taken', 'missed')
            OR (status = 'scheduled' AND scheduled_at <= NOW())
       )::int AS due_count
     FROM medication_logs
     WHERE patient_id = $1
       AND scheduled_at >= NOW() - ($2 * INTERVAL '1 day')
       AND scheduled_at <= NOW()`,
    [patientId, days]
  );

  const taken = rows[0]?.taken_count ?? 0;
  const due = rows[0]?.due_count ?? 0;
  if (due === 0) return 100;
  return Math.round((taken / due) * 100);
}

/**
 * Atomically transitions overdue scheduled doses to missed for the 15-min cron worker.
 */
export async function markOverdueDosesMissed(graceMinutes = 60, client = pool) {
  const { rows } = await client.query(
    `UPDATE medication_logs ml
     SET status = 'missed'
     FROM medications m
     WHERE ml.medication_id = m.id
       AND ml.status = 'scheduled'
       AND ml.scheduled_at <= NOW() - ($1 * INTERVAL '1 minute')
       AND m.is_active = TRUE
     RETURNING ml.id, ml.medication_id, ml.patient_id, ml.scheduled_at, m.name AS med_name, m.dose`,
    [graceMinutes]
  );
  return rows;
}

export async function listActiveDailyMedicationsForScheduleGen(client = pool) {
  const { rows } = await client.query(
    `SELECT m.id, m.patient_id, m.times_json, m.repeat_rule, u.timezone
     FROM medications m
     JOIN users u ON u.id = m.patient_id
     WHERE m.is_active = TRUE AND m.repeat_rule <> 'as_needed'`
  );
  return rows;
}
