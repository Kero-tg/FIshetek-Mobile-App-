import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import app from '../../src/app.js';
import { ROLES } from '../../src/constants/enums.js';
import { runDailyStreakReset } from '../../src/jobs/dailyStreakWorker.js';
import { runMissedDoseSweep } from '../../src/jobs/missedDoseWorker.js';
import { createActiveLink, createTestCaregiver, createTestDoctor, createTestPatient } from '../helpers/fixtures.js';
import { clearTransactionalTables, closePool, ensureTestDbReady, pool } from '../helpers/testDb.js';

describe('BE-028 Live PostgreSQL Concurrency (FOR UPDATE), BLE Deduplication & Cron Idempotency', () => {
  beforeAll(async () => {
    await ensureTestDbReady();
  });

  beforeEach(async () => {
    await clearTransactionalTables();
  });

  afterAll(async () => {
    await closePool();
  });

  it('prevents over-spending points under concurrent POST /rewards/redeem via SELECT ... FOR UPDATE', async () => {
    const patient = await createTestPatient({ points: 500 });

    const rewardsList = await request(app)
      .get('/api/v1/rewards')
      .set('Authorization', `Bearer ${patient.token}`);
    expect(rewardsList.status).toBe(200);
    const offer500 = rewardsList.body.offers.find((o) => o.points_cost === 500);
    expect(offer500).toBeTruthy();

    const [r1, r2] = await Promise.all([
      request(app)
        .post('/api/v1/rewards/redeem')
        .set('Authorization', `Bearer ${patient.token}`)
        .send({ offer_id: offer500.id }),
      request(app)
        .post('/api/v1/rewards/redeem')
        .set('Authorization', `Bearer ${patient.token}`)
        .send({ offer_id: offer500.id }),
    ]);

    const statuses = [r1.status, r2.status].sort((a, b) => a - b);
    expect(statuses).toEqual([200, 409]);

    const { rows } = await pool.query(
      `SELECT points FROM patient_profiles WHERE user_id = $1`,
      [patient.user.id]
    );
    expect(rows[0].points).toBe(0);

    const { rows: redRows } = await pool.query(
      `SELECT * FROM reward_redemptions WHERE patient_id = $1`,
      [patient.user.id]
    );
    expect(redRows).toHaveLength(1);
  });

  it('deduplicates BLE device sync readings via PostgreSQL partial unique index (device_id, recorded_at)', async () => {
    const patient = await createTestPatient({ points: 0 });

    const devRes = await request(app)
      .post('/api/v1/devices')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ name: 'Accu-Chek Guide', device_type: 'Glucometer' });
    expect(devRes.status).toBe(201);
    const deviceId = devRes.body.device.id;

    const readings = [
      { vital_type: 'glucose', value_primary: 110, recorded_at: '2026-12-20T07:00:00Z' },
      { vital_type: 'glucose', value_primary: 295, recorded_at: '2026-12-20T09:00:00Z' },
    ];

    const sync1 = await request(app)
      .post(`/api/v1/devices/${deviceId}/sync`)
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ readings });
    expect(sync1.status).toBe(200);
    expect(sync1.body.synced_count).toBe(2);
    expect(sync1.body.skipped_duplicates).toBe(0);
    expect(sync1.body.alerts_triggered).toHaveLength(1);
    expect(sync1.body.points_earned).toBe(20);

    // Second identical sync inserts 0 new readings, fires 0 alerts, awards 0 points
    const sync2 = await request(app)
      .post(`/api/v1/devices/${deviceId}/sync`)
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ readings });
    expect(sync2.status).toBe(200);
    expect(sync2.body.synced_count).toBe(0);
    expect(sync2.body.skipped_duplicates).toBe(2);
    expect(sync2.body.alerts_triggered).toHaveLength(0);
    expect(sync2.body.points_earned).toBe(0);

    const { rows: vitalRows } = await pool.query(
      `SELECT id FROM vital_readings WHERE patient_id = $1`,
      [patient.user.id]
    );
    expect(vitalRows).toHaveLength(2);
  });

  it('runs missed-dose cron and streak reset idempotently against real PostgreSQL', async () => {
    const patient = await createTestPatient({ streak_days: 5 });
    const doctor = await createTestDoctor();
    const caregiver = await createTestCaregiver();

    await createActiveLink({
      patientId: patient.user.id,
      linkedUserId: doctor.user.id,
      linkedRole: ROLES.DOCTOR,
    });
    await createActiveLink({
      patientId: patient.user.id,
      linkedUserId: caregiver.user.id,
      linkedRole: ROLES.CAREGIVER,
    });

    // Mark patient last_streak_date to 3 days ago so dailyStreakWorker resets it
    await pool.query(
      `UPDATE patient_profiles SET last_streak_date = CURRENT_DATE - INTERVAL '3 days' WHERE user_id = $1`,
      [patient.user.id]
    );

    const medRes = await request(app)
      .post('/api/v1/medications')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({
        name: 'Metformin',
        dose: '500 mg',
        form: 'pill',
        repeat_rule: 'daily',
        times_json: ['08:00'],
      });
    expect(medRes.status).toBe(201);
    const medId = medRes.body.medication.id;

    // Replace today's auto-generated 08:00 log with 1 deterministic overdue scheduled dose (90 min ago)
    const overdueAt = new Date(Date.now() - 90 * 60 * 1000);
    await pool.query(`DELETE FROM medication_logs WHERE medication_id = $1`, [medId]);
    await pool.query(
      `INSERT INTO medication_logs (medication_id, patient_id, scheduled_at, status)
       VALUES ($1, $2, $3, 'scheduled')`,
      [medId, patient.user.id, overdueAt]
    );

    const firstSweepCount = await runMissedDoseSweep();
    expect(firstSweepCount).toBe(1);

    const secondSweepCount = await runMissedDoseSweep();
    expect(secondSweepCount).toBe(0);

    const { rows: alerts } = await pool.query(
      `SELECT severity, title FROM alerts WHERE patient_id = $1`,
      [patient.user.id]
    );
    expect(alerts).toHaveLength(1);
    expect(alerts[0].severity).toBe('Reminder');

    // Run streak reset
    const resetCount = await runDailyStreakReset();
    expect(resetCount).toBe(1);

    const { rows: profRows } = await pool.query(
      `SELECT streak_days FROM patient_profiles WHERE user_id = $1`,
      [patient.user.id]
    );
    expect(profRows[0].streak_days).toBe(0);
  });
});
