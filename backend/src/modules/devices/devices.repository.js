import { pool } from '../../db/pool.js';

export async function listDevicesForPatient(patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM connected_devices WHERE patient_id = $1 ORDER BY name ASC`,
    [patientId]
  );
  return rows;
}

export async function insertDevice({ patient_id, name, device_type }, client = pool) {
  const { rows } = await client.query(
    `INSERT INTO connected_devices (patient_id, name, device_type, connected)
     VALUES ($1, $2, $3, TRUE)
     RETURNING *`,
    [patient_id, name.trim(), device_type.trim()]
  );
  return rows[0];
}

export async function findDeviceByIdForPatient(deviceId, patientId, client = pool) {
  const { rows } = await client.query(
    `SELECT * FROM connected_devices WHERE id = $1 AND patient_id = $2 LIMIT 1`,
    [deviceId, patientId]
  );
  return rows[0] || null;
}

/**
 * Inserts a synced reading only if (device_id, recorded_at) has not been synced before.
 * Returns the inserted row or null when skipped as a duplicate.
 */
export async function insertSyncedReadingIfNew(
  { patient_id, device_id, vital_type, value_primary, value_secondary = null, tag = null, status, recorded_at },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO vital_readings (
       patient_id, device_id, vital_type, value_primary, value_secondary,
       tag, source, status, recorded_at
     ) VALUES ($1, $2, $3, $4, $5, $6, 'device_sync', $7, $8)
     ON CONFLICT (device_id, recorded_at) WHERE device_id IS NOT NULL DO NOTHING
     RETURNING *`,
    [patient_id, device_id, vital_type, value_primary, value_secondary, tag, status, recorded_at]
  );
  return rows[0] || null;
}

export async function touchDeviceLastSynced(deviceId, client = pool) {
  await client.query(
    `UPDATE connected_devices SET last_synced_at = NOW(), connected = TRUE WHERE id = $1`,
    [deviceId]
  );
}
