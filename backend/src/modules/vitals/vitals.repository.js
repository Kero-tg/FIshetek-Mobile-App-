import { pool } from '../../db/pool.js';

export async function insertVitalReading(
  {
    patient_id,
    device_id = null,
    vital_type,
    value_primary,
    value_secondary = null,
    tag = null,
    note = null,
    source = 'manual',
    status,
    recorded_at = new Date(),
  },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO vital_readings (
       patient_id, device_id, vital_type, value_primary, value_secondary,
       tag, note, source, status, recorded_at
     ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
     RETURNING *`,
    [
      patient_id,
      device_id,
      vital_type,
      value_primary,
      value_secondary,
      tag,
      note,
      source,
      status,
      recorded_at,
    ]
  );
  return rows[0];
}

export async function findVitalReadingByIdForPatient(readingId, patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM vital_readings WHERE id = $1 AND patient_id = $2 LIMIT 1`,
    [readingId, patientId]
  );
  return rows[0] || null;
}

export async function updateLatestPatientWeight(patientId, weightKg, recordedAt, client = pool) {
  await client.query(
    `UPDATE patient_profiles pp
     SET weight_kg = $2
     WHERE pp.user_id = $1
       AND NOT EXISTS (
         SELECT 1 FROM vital_readings vr
         WHERE vr.patient_id = $1
           AND vr.vital_type = 'weight'
           AND vr.recorded_at > $3
       )`,
    [patientId, weightKg, recordedAt]
  );
}

/**
 * Fetches 24h baseline min weight and ~7d reference weight prior to recordedAt for Heart Failure checks.
 */
export async function getWeightBaselines(patientId, recordedAt, client = pool) {
  const { rows: rows24h } = await client.query(
    `SELECT MIN(value_primary) AS min_24h
     FROM vital_readings
     WHERE patient_id = $1
       AND vital_type = 'weight'
       AND recorded_at >= ($2::timestamptz - INTERVAL '24 hours')
       AND recorded_at < $2::timestamptz`,
    [patientId, recordedAt]
  );

  const { rows: rows7d } = await client.query(
    `SELECT value_primary AS ref_7d
     FROM vital_readings
     WHERE patient_id = $1
       AND vital_type = 'weight'
       AND recorded_at BETWEEN ($2::timestamptz - INTERVAL '8 days') AND ($2::timestamptz - INTERVAL '6 days')
     ORDER BY ABS(EXTRACT(EPOCH FROM (recorded_at - ($2::timestamptz - INTERVAL '7 days')))) ASC
     LIMIT 1`,
    [patientId, recordedAt]
  );

  return {
    min24h: rows24h[0]?.min_24h !== null && rows24h[0]?.min_24h !== undefined
      ? Number(rows24h[0].min_24h)
      : null,
    ref7d: rows7d[0]?.ref_7d !== null && rows7d[0]?.ref_7d !== undefined
      ? Number(rows7d[0].ref_7d)
      : null,
  };
}

export async function listVitals(
  { patientId, type = null, allowGlucose = true, allowOtherVitals = true, limit, offset },
  client = pool
) {
  const params = [patientId];
  let whereSql = 'WHERE patient_id = $1';

  if (type) {
    params.push(type);
    whereSql += ` AND vital_type = $${params.length}`;
  } else {
    if (!allowGlucose && allowOtherVitals) {
      whereSql += ` AND vital_type <> 'glucose'`;
    } else if (allowGlucose && !allowOtherVitals) {
      whereSql += ` AND vital_type = 'glucose'`;
    }
  }

  const { rows } = await client.query(
    `SELECT * FROM vital_readings
     ${whereSql}
     ORDER BY recorded_at DESC
     LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, limit, offset]
  );

  const { rows: countRows } = await client.query(
    `SELECT COUNT(*)::int AS total FROM vital_readings ${whereSql}`,
    params
  );

  return { rows, total: countRows[0]?.total ?? 0 };
}
