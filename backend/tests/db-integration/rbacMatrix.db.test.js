import crypto from 'node:crypto';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import app from '../../src/app.js';
import { clearTransactionalTables, closePool, ensureTestDbReady, pool } from '../helpers/testDb.js';

describe('BE-026 Live PostgreSQL RBAC, Onboarding & ConsentGuard Matrix', () => {
  beforeAll(async () => {
    await ensureTestDbReady();
  }, 30000);

  beforeEach(async () => {
    await clearTransactionalTables();
  }, 15000);

  afterAll(async () => {
    await closePool();
  });

  async function verifyLatestOtpForEmail(email, endpoint = '/api/v1/auth/register/verify-otp') {
    const { rows: otpRows } = await pool.query(
      `SELECT lo.id, lo.user_id
       FROM login_otps lo
       JOIN users u ON u.id = lo.user_id
       WHERE u.email = $1 AND lo.used_at IS NULL
       ORDER BY lo.created_at DESC
       LIMIT 1`,
      [email.toLowerCase()]
    );
    expect(otpRows).toHaveLength(1);
    const knownCode = '654321';
    const knownHash = crypto.createHash('sha256').update(knownCode).digest('hex');
    await pool.query('UPDATE login_otps SET token_hash = $1 WHERE id = $2', [
      knownHash,
      otpRows[0].id,
    ]);
    const verified = await request(app).post(endpoint).send({
      email,
      code: knownCode,
    });
    expect(verified.status).toBe(200);
    return verified.body;
  }

  async function registerAndSetRole({ full_name, email, role }) {
    const reg = await request(app)
      .post('/api/v1/auth/register')
      .send({ full_name, email, password: 'Password123!' });
    expect(reg.status).toBe(201);
    expect(reg.body.otp_required).toBe(true);

    const verified = await verifyLatestOtpForEmail(email, '/api/v1/auth/register/verify-otp');
    const token = verified.access_token;

    const roleRes = await request(app)
      .post('/api/v1/users/role')
      .set('Authorization', `Bearer ${token}`)
      .send({ role });
    expect(roleRes.status).toBe(200);

    // Re-login or inspect me — authGuard loads fresh role directly from PostgreSQL
    return { userId: verified.user.id, token, refreshToken: verified.refresh_token };
  }

  it('executes full onboarding, link consent loop, Ask-first=403, Caregiver read-only, Doctor write bounds, and revocation against PostgreSQL', async () => {
    // 1. Register & onboard Patient
    const patient = await registerAndSetRole({
      full_name: 'Ahmed Ali',
      email: 'ahmed@dbtest.local',
      role: 'Patient',
    });

    const pProfile = await request(app)
      .put('/api/v1/patients/profile')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({
        full_name: 'Ahmed Ali',
        dob: '1990-05-14',
        gender: 'Male',
        height_cm: 175,
        weight_kg: 76,
      });
    expect(pProfile.status).toBe(200);
    expect(pProfile.body.share_code).toMatch(/^\d{6}$/);
    const shareCode = pProfile.body.share_code;

    const condRes = await request(app)
      .put('/api/v1/patients/conditions')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ conditions: ['Diabetes', 'Hypertension'], diabetes_type: 'Type 2' });
    expect(condRes.status).toBe(200);

    // 2. Register Caregiver & Doctor (enforce mandatory license_number = 422)
    const caregiver = await registerAndSetRole({
      full_name: 'Mona Ali',
      email: 'mona@dbtest.local',
      role: 'Caregiver',
    });
    const cgProfile = await request(app)
      .put('/api/v1/caregivers/profile')
      .set('Authorization', `Bearer ${caregiver.token}`)
      .send({ full_name: 'Mona Ali', phone: '+201001112233', relationship: 'Sister' });
    expect(cgProfile.status).toBe(200);

    const doctor = await registerAndSetRole({
      full_name: 'Sara Mahmoud',
      email: 'sara@dbtest.local',
      role: 'Doctor',
    });

    // Doctor cannot request link before setting license_number profile
    const unprofiledReq = await request(app)
      .post('/api/v1/links/request')
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({ code: shareCode });
    expect(unprofiledReq.status).toBe(400);

    const badDocProfile = await request(app)
      .put('/api/v1/doctors/profile')
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({
        full_name: 'Dr. Sara Mahmoud',
        phone: '+201009998877',
        specialty_clinic: 'Endocrinology',
        license_number: '   ',
      });
    expect(badDocProfile.status).toBe(422);

    const docProfile = await request(app)
      .put('/api/v1/doctors/profile')
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({
        full_name: 'Dr. Sara Mahmoud',
        phone: '+201009998877',
        specialty_clinic: 'Endocrinology',
        license_number: 'EGY-MED-88421',
      });
    expect(docProfile.status).toBe(200);

    // 3. Linking & Consent Loop
    const wrongCode = await request(app)
      .post('/api/v1/links/request')
      .set('Authorization', `Bearer ${caregiver.token}`)
      .send({ code: '000000' });
    expect(wrongCode.status).toBe(404);

    // Unlinked Caregiver & Doctor blocked before approval
    expect(
      (
        await request(app)
          .get(`/api/v1/vitals?patient_id=${patient.userId}`)
          .set('Authorization', `Bearer ${doctor.token}`)
      ).status
    ).toBe(403);

    const cgReq = await request(app)
      .post('/api/v1/links/request')
      .set('Authorization', `Bearer ${caregiver.token}`)
      .send({ code: shareCode });
    expect(cgReq.status).toBe(201);

    const docReq = await request(app)
      .post('/api/v1/links/request')
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({ code: shareCode });
    expect(docReq.status).toBe(201);

    const pendingList = await request(app)
      .get('/api/v1/links/requests')
      .set('Authorization', `Bearer ${patient.token}`);
    expect(pendingList.status).toBe(200);
    expect(pendingList.body.data).toHaveLength(2);

    // Approve both
    const cgApprove = await request(app)
      .post(`/api/v1/links/requests/${cgReq.body.request_id}/respond`)
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ approve: true });
    expect(cgApprove.status).toBe(200);

    const docApprove = await request(app)
      .post(`/api/v1/links/requests/${docReq.body.request_id}/respond`)
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ approve: true });
    expect(docApprove.status).toBe(200);

    // Patient logs a glucose reading so reports/vitals have real data
    const logG = await request(app)
      .post('/api/v1/vitals')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ vital_type: 'glucose', value_primary: 112, tag: 'Fasting', source: 'manual' });
    expect(logG.status).toBe(201);

    // 4. Default permissions: glucose_readings = Allowed (200), reports_and_ai = Ask first (403!)
    expect(
      (
        await request(app)
          .get(`/api/v1/vitals?patient_id=${patient.userId}&type=glucose`)
          .set('Authorization', `Bearer ${caregiver.token}`)
      ).status
    ).toBe(200);

    const askFirstReport = await request(app)
      .get(`/api/v1/patients/${patient.userId}/reports`)
      .set('Authorization', `Bearer ${doctor.token}`);
    expect(askFirstReport.status).toBe(403);
    expect(askFirstReport.body.error.code).toBe('CONSENT_DENIED');

    // Patient flips reports_and_ai -> Allowed
    const patchPerm = await request(app)
      .patch('/api/v1/sharing/permissions')
      .set('Authorization', `Bearer ${patient.token}`)
      .send({ permissions: { reports_and_ai: 'Allowed' } });
    expect(patchPerm.status).toBe(200);

    const allowedReport = await request(app)
      .get(`/api/v1/patients/${patient.userId}/reports`)
      .set('Authorization', `Bearer ${doctor.token}`);
    expect(allowedReport.status).toBe(200);
    expect(allowedReport.body.average).toBe(112);

    // 5. Caregiver is strictly read-only (403 on all writes)
    const cgWriteAttempts = [
      ['post', '/api/v1/vitals', { vital_type: 'glucose', value_primary: 100 }],
      ['post', '/api/v1/medications', { name: 'Med', dose: '10mg', times_json: ['08:00'] }],
      ['post', '/api/v1/checkins', { feeling: 'Good', answers: [{ question_id: 'meds_taken', answer: 'yes' }] }],
      ['post', '/api/v1/symptoms', { symptoms: ['Headache'], severity: 'Mild' }],
      ['put', `/api/v1/patients/${patient.userId}/plan`, { plan_notes: 'hack' }],
      ['post', `/api/v1/patients/${patient.userId}/medications`, { name: 'Med', dose: '10mg', times_json: ['08:00'] }],
      ['post', '/api/v1/ai/chat', { message: 'hi' }],
    ];
    for (const [m, p, body] of cgWriteAttempts) {
      const r = await request(app)[m](p).set('Authorization', `Bearer ${caregiver.token}`).send(body);
      expect(r.status, `Caregiver ${m} ${p}`).toBe(403);
    }

    // 6. Doctor writes ONLY plan & medications (403 elsewhere)
    expect(
      (
        await request(app)
          .post('/api/v1/vitals')
          .set('Authorization', `Bearer ${doctor.token}`)
          .send({ vital_type: 'glucose', value_primary: 100 })
      ).status
    ).toBe(403);
    expect(
      (
        await request(app)
          .post('/api/v1/ai/chat')
          .set('Authorization', `Bearer ${doctor.token}`)
          .send({ message: 'hi' })
      ).status
    ).toBe(403);

    const planUpdate = await request(app)
      .put(`/api/v1/patients/${patient.userId}/plan`)
      .set('Authorization', `Bearer ${doctor.token}`)
      .send({ thresholds: { glucose_high: 240 }, plan_notes: 'Check twice daily' });
    expect(planUpdate.status).toBe(200);
    expect(planUpdate.body.change_log_id).toBeTruthy();

    // 7. Revoking Doctor link immediately blocks reads and plan edits (403)
    const revokeRes = await request(app)
      .delete(`/api/v1/links/${docApprove.body.link_id}`)
      .set('Authorization', `Bearer ${patient.token}`);
    expect(revokeRes.status).toBe(200);

    expect(
      (
        await request(app)
          .get(`/api/v1/vitals?patient_id=${patient.userId}`)
          .set('Authorization', `Bearer ${doctor.token}`)
      ).status
    ).toBe(403);
    expect(
      (
        await request(app)
          .put(`/api/v1/patients/${patient.userId}/plan`)
          .set('Authorization', `Bearer ${doctor.token}`)
          .send({ plan_notes: 'After revoke' })
      ).status
    ).toBe(403);
  });

  it('requires email OTP step on POST /auth/login and exchanges valid OTP once via POST /auth/login/verify-otp', async () => {
    const reg = await request(app).post('/api/v1/auth/register').send({
      full_name: 'Omar Login',
      email: 'omar.otp@dbtest.local',
      password: 'Password123!',
    });
    expect(reg.status).toBe(201);
    expect(reg.body.otp_required).toBe(true);
    const regVerified = await verifyLatestOtpForEmail(
      'omar.otp@dbtest.local',
      '/api/v1/auth/register/verify-otp'
    );

    const badPass = await request(app).post('/api/v1/auth/login').send({
      email: 'omar.otp@dbtest.local',
      password: 'WrongPassword!',
    });
    expect(badPass.status).toBe(401);

    const loginStep = await request(app).post('/api/v1/auth/login').send({
      email: 'omar.otp@dbtest.local',
      password: 'Password123!',
    });
    expect(loginStep.status).toBe(200);
    expect(loginStep.body.otp_required).toBe(true);
    expect(loginStep.body.access_token).toBeUndefined();

    const { rows: otpRows } = await pool.query(
      'SELECT id, used_at FROM login_otps WHERE user_id = $1 AND used_at IS NULL ORDER BY created_at DESC LIMIT 1',
      [regVerified.user.id]
    );
    expect(otpRows).toHaveLength(1);
    expect(otpRows[0].used_at).toBeNull();

    // Inject known hash matching test OTP code to verify full HTTP -> PostgreSQL exchange & replay lock
    const knownCode = '654321';
    const knownHash = crypto.createHash('sha256').update(knownCode).digest('hex');
    await pool.query('UPDATE login_otps SET token_hash = $1 WHERE id = $2', [
      knownHash,
      otpRows[0].id,
    ]);

    const badCode = await request(app).post('/api/v1/auth/login/verify-otp').send({
      email: 'omar.otp@dbtest.local',
      code: '111111',
    });
    expect(badCode.status).toBe(401);

    const verified = await request(app).post('/api/v1/auth/login/verify-otp').send({
      email: 'omar.otp@dbtest.local',
      code: knownCode,
    });
    expect(verified.status).toBe(200);
    expect(verified.body.access_token).toBeTruthy();
    expect(verified.body.refresh_token).toBeTruthy();
    expect(verified.body.user.email).toBe('omar.otp@dbtest.local');

    const replay = await request(app).post('/api/v1/auth/login/verify-otp').send({
      email: 'omar.otp@dbtest.local',
      code: knownCode,
    });
    expect(replay.status).toBe(401);
  });
});
