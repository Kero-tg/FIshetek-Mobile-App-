import { describe, expect, it } from 'vitest';
import { PERMISSION_VALUES, ROLES } from '../../src/constants/enums.js';
import { consentGuard } from '../../src/middleware/consentGuard.js';

function runMiddleware(middleware, req) {
  return new Promise((resolve) => {
    middleware(req, {}, (err) => resolve(err || null));
  });
}

describe('consentGuard middleware', () => {
  const patientId = '11111111-1111-4111-8111-111111111111';
  const otherPatientId = '22222222-2222-4222-8222-222222222222';
  const caregiverId = '33333333-3333-4333-8333-333333333333';
  const doctorId = '44444444-4444-4444-8444-444444444444';

  it('allows Patient to access own data and blocks accessing another patient', async () => {
    const guard = consentGuard({ category: 'glucose_readings', mode: 'read' });

    const ownErr = await runMiddleware(guard, {
      user: { id: patientId, role: ROLES.PATIENT },
      query: {},
      params: {},
    });
    expect(ownErr).toBeNull();

    const otherErr = await runMiddleware(guard, {
      user: { id: patientId, role: ROLES.PATIENT },
      query: { patient_id: otherPatientId },
      params: {},
    });
    expect(otherErr?.statusCode).toBe(403);
  });

  it('treats "Ask first" and "Not shared" identically as 403 CONSENT_DENIED', async () => {
    const linkWithAskFirst = {
      id: 'link-1',
      patient_id: patientId,
      linked_user_id: caregiverId,
      linked_role: ROLES.CAREGIVER,
      permissions_json: {
        glucose_readings: PERMISSION_VALUES.ALLOWED,
        reports_and_ai: PERMISSION_VALUES.ASK_FIRST,
        medication_data: PERMISSION_VALUES.NOT_SHARED,
      },
    };

    const allowedGuard = consentGuard({
      category: 'glucose_readings',
      mode: 'read',
      findLinkFn: async () => linkWithAskFirst,
    });
    const askFirstGuard = consentGuard({
      category: 'reports_and_ai',
      mode: 'read',
      findLinkFn: async () => linkWithAskFirst,
    });
    const notSharedGuard = consentGuard({
      category: 'medication_data',
      mode: 'read',
      findLinkFn: async () => linkWithAskFirst,
    });

    expect(
      await runMiddleware(allowedGuard, {
        user: { id: caregiverId, role: ROLES.CAREGIVER },
        query: { patient_id: patientId },
        params: {},
      })
    ).toBeNull();

    const askErr = await runMiddleware(askFirstGuard, {
      user: { id: caregiverId, role: ROLES.CAREGIVER },
      query: { patient_id: patientId },
      params: {},
    });
    expect(askErr?.statusCode).toBe(403);
    expect(askErr?.code).toBe('CONSENT_DENIED');

    const deniedErr = await runMiddleware(notSharedGuard, {
      user: { id: caregiverId, role: ROLES.CAREGIVER },
      query: { patient_id: patientId },
      params: {},
    });
    expect(deniedErr?.statusCode).toBe(403);
    expect(deniedErr?.code).toBe('CONSENT_DENIED');
  });

  it('blocks unlinked or revoked Caregiver/Doctor with 403', async () => {
    const guard = consentGuard({
      category: 'glucose_readings',
      mode: 'read',
      findLinkFn: async () => null,
    });

    const err = await runMiddleware(guard, {
      user: { id: doctorId, role: ROLES.DOCTOR },
      query: { patient_id: patientId },
      params: {},
    });
    expect(err?.statusCode).toBe(403);
    expect(err?.code).toBe('CONSENT_DENIED');
  });

  it('blocks Caregiver writes (403) and blocks Doctor non-plan writes (403)', async () => {
    const activeLink = {
      id: 'link-2',
      patient_id: patientId,
      linked_user_id: doctorId,
      linked_role: ROLES.DOCTOR,
      permissions_json: { glucose_readings: PERMISSION_VALUES.ALLOWED },
    };

    const doctorWriteGuard = consentGuard({
      mode: 'doctor_write',
      findLinkFn: async () => activeLink,
    });

    const cgErr = await runMiddleware(doctorWriteGuard, {
      user: { id: caregiverId, role: ROLES.CAREGIVER },
      params: { id: patientId },
      query: {},
    });
    expect(cgErr?.statusCode).toBe(403);

    const patErr = await runMiddleware(doctorWriteGuard, {
      user: { id: patientId, role: ROLES.PATIENT },
      params: { id: patientId },
      query: {},
    });
    expect(patErr?.statusCode).toBe(403);

    const docOk = await runMiddleware(doctorWriteGuard, {
      user: { id: doctorId, role: ROLES.DOCTOR },
      params: { id: patientId },
      query: {},
    });
    expect(docOk).toBeNull();

    const generalWriteGuard = consentGuard({
      mode: 'write',
      findLinkFn: async () => activeLink,
    });
    const docOtherWriteErr = await runMiddleware(generalWriteGuard, {
      user: { id: doctorId, role: ROLES.DOCTOR },
      params: { id: patientId },
      query: {},
    });
    expect(docOtherWriteErr?.statusCode).toBe(403);
  });

  it('supports optionalPatientId on read for linked scope (GET /alerts)', async () => {
    const guard = consentGuard({
      mode: 'read',
      optionalPatientId: true,
      findLinkFn: async () => null,
    });
    const req = { user: { id: caregiverId, role: ROLES.CAREGIVER }, query: {}, params: {} };
    const err = await runMiddleware(guard, req);
    expect(err).toBeNull();
    expect(req.linkedPatientScope).toBe(true);
  });
});
