import { pool } from '../../db/pool.js';

export async function updateUserBasicInfo(userId, { full_name, phone }, client = pool) {
  const { rows } = await client.query(
    `UPDATE users
     SET full_name = COALESCE($1, full_name),
         phone = COALESCE($2, phone),
         updated_at = NOW()
     WHERE id = $3
     RETURNING id, full_name, phone, email, role`,
    [full_name ?? null, phone ?? null, userId]
  );
  return rows[0] || null;
}

export async function findPatientProfile(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM patient_profiles WHERE user_id = $1 LIMIT 1`,
    [userId]
  );
  return rows[0] || null;
}

export async function upsertPatientProfile(
  userId,
  { dob, gender, height_cm, weight_kg, emergency_contact, pef_personal_best, share_code },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO patient_profiles (
       user_id, dob, gender, height_cm, weight_kg, emergency_contact, share_code, pef_personal_best
     ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
     ON CONFLICT (user_id) DO UPDATE SET
       dob = EXCLUDED.dob,
       gender = COALESCE(EXCLUDED.gender, patient_profiles.gender),
       height_cm = EXCLUDED.height_cm,
       weight_kg = EXCLUDED.weight_kg,
       emergency_contact = COALESCE(EXCLUDED.emergency_contact, patient_profiles.emergency_contact),
       pef_personal_best = COALESCE(EXCLUDED.pef_personal_best, patient_profiles.pef_personal_best)
     RETURNING *`,
    [
      userId,
      dob,
      gender ?? null,
      height_cm,
      weight_kg,
      emergency_contact ?? null,
      share_code,
      pef_personal_best ?? null,
    ]
  );
  return rows[0];
}

export async function replacePatientConditions(patientId, conditions, diabetesType, client = pool) {
  await client.query(`DELETE FROM patient_conditions WHERE patient_id = $1`, [patientId]);
  for (const cond of conditions) {
    await client.query(
      `INSERT INTO patient_conditions (patient_id, condition_name) VALUES ($1, $2)`,
      [patientId, cond]
    );
  }
  const hasDiabetes = conditions.includes('Diabetes');
  await client.query(
    `UPDATE patient_profiles SET diabetes_type = $1 WHERE user_id = $2`,
    [hasDiabetes ? (diabetesType ?? null) : null, patientId]
  );
  return { conditions, diabetes_type: hasDiabetes ? (diabetesType ?? null) : null };
}

export async function upsertCaregiverProfile(userId, { relationship }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO caregiver_profiles (user_id, relationship, updated_at)
     VALUES ($1, $2, NOW())
     ON CONFLICT (user_id) DO UPDATE SET
       relationship = EXCLUDED.relationship,
       updated_at = NOW()
     RETURNING *`,
    [userId, relationship.trim()]
  );
  return rows[0];
}

export async function upsertDoctorProfile(
  userId,
  { specialty_clinic, license_number },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO doctor_profiles (user_id, specialty_clinic, license_number, updated_at)
     VALUES ($1, $2, $3, NOW())
     ON CONFLICT (user_id) DO UPDATE SET
       specialty_clinic = EXCLUDED.specialty_clinic,
       license_number = EXCLUDED.license_number,
       updated_at = NOW()
     RETURNING *`,
    [userId, specialty_clinic.trim(), license_number.trim()]
  );
  return rows[0];
}
