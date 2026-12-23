import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import app from '../../src/app.js';
import { ROLES } from '../../src/constants/enums.js';
import { createActiveLink, createTestCaregiver, createTestDoctor, createTestPatient } from '../helpers/fixtures.js';
import { clearTransactionalTables, closePool, ensureTestDbReady, pool } from '../helpers/testDb.js';

describe('BE-027 Live PostgreSQL Clinical Engine, Escalations, Check-in & Doctor Audit', () => {
  beforeAll(async () => {
    await ensureTestDbReady();
  });

  beforeEach(async () => {
    await clearTransactionalTables();
  });

  afterAll(async () => {
    await closePool();
  });

  it('escalates low-BP Warning to Critical via POST /symptoms with reading_id and preserves dismissed alerts', async () => {
    const patient = await createTestPatient({ conditions: ['Hypertension'] });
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

    // 1. Low BP reading triggers Warning + low_bp_symptoms prompt
    const lowBp = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ vital_type: 'bp', value_primary: 84, value_secondary: 55, source: 'manual' });
    expect(lowBp.status).toBe(201);
    expect(lowBp.body.follow_up_prompt).toBe('low_bp_symptoms');
    expect(lowBp.body.alert_triggered.severity).toBe('Warning');

    const readingId = lowBp.body.reading.id;
    const alertId = lowBp.body.alert_triggered.id;

    // 2. Follow-up symptom with reading_id upgrades alert row in PostgreSQL to Critical
    const symRes = await request(app)
      .post('/api/v1/symptoms')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({
        symptoms: ['Dizziness', 'Fainting'],
        severity: 'Moderate',
        reading_id: readingId,
      });
    expect(symRes.status).toBe(201);
    expect(symRes.body.alert_triggered.id).toBe(alertId);
    expect(symRes.body.alert_triggered.severity).toBe('Critical');
    expect(symRes.body.points_earned).toBe(5);

    // 3. Dismiss sets patient_acknowledged_at and NEVER deletes the alert
    const dismissRes = await request(app)
      .post(`/api/v1/alerts/${alertId}/dismiss`)
      .set('Authorization', `Bearer ${patient.token}`)
      .send({});
    expect(dismissRes.status).toBe(200);
    expect(dismissRes.body.acknowledged_at).toBeTruthy();

    const docAlerts = await request(app)
      .get(`/api/v1/alerts?patient_id=${patient.user.id}`)
      .set('Authorization', `Bearer ${doctor.token}`);
    expect(docAlerts.status).toBe(200);
    expect(docAlerts.body.data).toHaveLength(1);
    expect(docAlerts.body.data[0].severity).toBe('Critical');
    expect(docAlerts.body.data[0].patient_acknowledged_at).toBeTruthy();
  });

  it('enforces Heart Failure 24h weight gain Warning->Critical escalation, Asthma null PEF guard, and COPD 89% SpO2', async () => {
    const hfAsthmaCopd = await createTestPatient({
      conditions: ['HeartFailure', 'Asthma', 'COPD'],
      pef_personal_best: null,
      weight_kg: 80.0,
    });

    // COPD SpO2 = 89% -> In target, NO alert
    const spo2Ok = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({ vital_type: 'spo2', value_primary: 89 });
    expect(spo2Ok.status).toBe(201);
    expect(spo2Ok.body.status).toBe('In target');
    expect(spo2Ok.body.alert_triggered).toBeNull();

    // COPD SpO2 = 87% -> Critical
    const spo2Crit = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({ vital_type: 'spo2', value_primary: 87 });
    expect(spo2Crit.status).toBe(201);
    expect(spo2Crit.body.alert_triggered.severity).toBe('Critical');

    // Asthma PEF without pef_personal_best -> needs_personal_best: true, NO alert
    const pefNoBest = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({ vital_type: 'pef', value_primary: 210 });
    expect(pefNoBest.status).toBe(201);
    expect(pefNoBest.body.needs_personal_best).toBe(true);
    expect(pefNoBest.body.alert_triggered).toBeNull();

    // Heart Failure weight gain (>= 1.0 kg within 24h) -> Warning only
    const w1Time = new Date(Date.now() - 4 * 60 * 60 * 1000).toISOString();
    const w1 = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({ vital_type: 'weight', value_primary: 80.0, recorded_at: w1Time });
    expect(w1.status).toBe(201);

    const w2 = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({ vital_type: 'weight', value_primary: 81.3 });
    expect(w2.status).toBe(201);
    expect(w2.body.alert_triggered.severity).toBe('Warning');

    // Escalate HF weight gain with Severe Shortness of breath -> Critical
    const hfEsc = await request(app)
      .post('/api/v1/symptoms')
      .set('Authorization', `Bearer ${hfAsthmaCopd.token}`)
      .send({
        symptoms: ['Shortness of breath'],
        severity: 'Severe',
        reading_id: w2.body.reading.id,
      });
    expect(hfEsc.status).toBe(201);
    expect(hfEsc.body.alert_triggered.severity).toBe('Critical');
  });

  it('deduplicates multi-condition Check-in questions and enforces 1-per-day 409 + Doctor medication audit log', async () => {
    const patient = await createTestPatient({
      conditions: ['Hypertension', 'HeartFailure', 'COPD'],
      language: 'en',
    });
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

    // Check-in questions deduplication: meds_taken & breath_worse appear once
    const qRes = await request(app)
      .get('/api/v1/checkins/questions')
      .set('Authorization', `Bearer ${patient.token}`);
    expect(qRes.status).toBe(200);
    const ids = qRes.body.data.map((q) => q.question_id);
    expect(new Set(ids).size).toBe(ids.length);
    expect(ids).toContain('breath_worse');
    expect(ids).toContain('meds_taken');

    const c1 = await request(app)
      .post('/api/v1/checkins')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({
        feeling: 'Not well',
        answers: [{ question_id: 'breath_worse', answer: 'yes' }],
      });
    expect(c1.status).toBe(201);
    expect(c1.body.alert_triggered.severity).toBe('Critical');

    // Second check-in same day -> 409 DUPLICATE_CHECKIN from PostgreSQL unique index
    const c2 = await request(app)
      .post('/api/v1/checkins')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({
        feeling: 'Good',
        answers: [{ question_id: 'meds_taken', answer: 'yes' }],
      });
    expect(c2.status).toBe(409);
    expect(c2.body.error.code).toBe('DUPLICATE_CHECKIN');

    // Doctor adds and updates medication -> writes plan_change_log and notifies Patient + Caregiver
    const addMed = await request(app)
      .post(`/api/v1/patients/${patient.user.id}/medications`)
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({
        name: 'Furosemide',
        dose: '40 mg',
        form: 'pill',
        repeat_rule: 'daily',
        times_json: ['08:00'],
      });
    expect(addMed.status).toBe(201);
    const medId = addMed.body.medication.id;

    const updMed = await request(app)
      .put(`/api/v1/patients/${patient.user.id}/medications/${medId}`)
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({ dose: '20 mg', times_json: ['09:00', '21:00'] });
    expect(updMed.status).toBe(200);

    const { rows: auditRows } = await pool.query(
      `SELECT entity, changes_json FROM plan_change_log WHERE patient_id = $1 ORDER BY created_at ASC`,
      [patient.user.id]
    );
    expect(auditRows).toHaveLength(2);
    expect(auditRows[1].changes_json.before.dose).toBe('40 mg');
    expect(auditRows[1].changes_json.after.dose).toBe('20 mg');

    const cgNotifs = await request(app)
      .get('/api/v1/notifications')
      .set('Authorization', `Bearer ${caregiver.token}`);
    expect(
      cgNotifs.body.data.some((n) => n.category === 'medication_updated')
    ).toBe(true);
  });
});
