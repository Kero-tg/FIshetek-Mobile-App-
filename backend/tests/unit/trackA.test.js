import { describe, expect, it, vi } from 'vitest';
import request from 'supertest';
import app from '../../src/app.js';
import { DEFAULT_PERMISSIONS, ROLES } from '../../src/constants/enums.js';
import { createAuthService } from '../../src/modules/auth/auth.service.js';
import { createLinksService } from '../../src/modules/links/links.service.js';
import { createProfilesService } from '../../src/modules/profiles/profiles.service.js';
import { doctorProfileSchema } from '../../src/modules/profiles/profiles.validator.js';
import { createUsersService } from '../../src/modules/users/users.service.js';

const fakeTransaction = async (work) => work({ fakeClient: true });

describe('Track A — Auth, Users, Profiles & Links', () => {
  it('rejects invalid registration body with 422 VALIDATION_ERROR via HTTP', async () => {
    const res = await request(app).post('/api/v1/auth/register').send({
      full_name: 'A',
      email: 'not-an-email',
      password: '123',
    });
    expect(res.status).toBe(422);
    expect(res.body.error.code).toBe('VALIDATION_ERROR');
    expect(res.body.error.details.length).toBeGreaterThanOrEqual(2);
  });

  it('requires non-empty license_number for Doctor profile (Rule 6)', () => {
    const parsed = doctorProfileSchema.body.safeParse({
      full_name: 'Dr. Sara',
      phone: '+201001112223',
      specialty_clinic: 'Endocrinology',
      license_number: '   ',
    });
    expect(parsed.success).toBe(false);
  });

  it('registers with email OTP, verifies signup OTP, allows resending while unverified, and rotates refresh tokens', async () => {
    let storedUser = null;
    const storedTokens = new Map();
    const otps = [];
    const sendEmailFn = vi.fn(async () => ({ delivered: true }));

    const repo = {
      findUserByEmail: vi.fn(async () => storedUser),
      createUser: vi.fn(async (data) => {
        storedUser = {
          id: 'u-1',
          role: null,
          language: 'en',
          timezone: 'Africa/Cairo',
          email_verified_at: null,
          ...data,
        };
        return storedUser;
      }),
      updatePendingUnverifiedUser: vi.fn(async ({ full_name, password_hash }) => {
        storedUser = { ...storedUser, full_name, password_hash };
        return storedUser;
      }),
      markEmailVerified: vi.fn(async () => {
        storedUser = { ...storedUser, email_verified_at: new Date() };
        return storedUser;
      }),
      invalidatePendingLoginOtps: vi.fn(async () => {
        for (const o of otps) {
          if (!o.used_at) o.used_at = new Date();
        }
      }),
      insertLoginOtp: vi.fn(async (row) => {
        const rec = { id: `otp-${otps.length + 1}`, used_at: null, ...row };
        otps.push(rec);
        return rec;
      }),
      findValidLoginOtp: vi.fn(async (_uid, hash) => {
        return otps.find((o) => o.token_hash === hash && !o.used_at) || null;
      }),
      markLoginOtpUsed: vi.fn(async (id) => {
        const o = otps.find((x) => x.id === id);
        if (o) o.used_at = new Date();
      }),
      insertRefreshToken: vi.fn(async (row) => {
        storedTokens.set(row.token_hash, { ...row, revoked_at: null });
        return row;
      }),
      findActiveRefreshToken: vi.fn(async (hash) => {
        const entry = storedTokens.get(hash);
        if (!entry || entry.revoked_at) return null;
        return { ...entry, role: storedUser.role };
      }),
      revokeRefreshTokenByHash: vi.fn(async (hash) => {
        const entry = storedTokens.get(hash);
        if (entry) entry.revoked_at = new Date();
        return Boolean(entry);
      }),
    };

    const service = createAuthService({ repo, runTransaction: fakeTransaction, sendEmailFn });
    const reg1 = await service.register({
      full_name: 'Ahmed',
      email: 'ahmed@test.local',
      password: 'Password123!',
    });
    expect(reg1.otp_required).toBe(true);
    expect(reg1.email).toBe('ahmed@test.local');
    expect(sendEmailFn).toHaveBeenCalledTimes(1);

    // Re-registering before verification updates the pending user and sends a fresh OTP
    const reg2 = await service.register({
      full_name: 'Ahmed Ali',
      email: 'ahmed@test.local',
      password: 'Password123!',
    });
    expect(reg2.otp_required).toBe(true);
    expect(sendEmailFn).toHaveBeenCalledTimes(2);
    const codeMatch = sendEmailFn.mock.calls[1][0].text.match(/(\d{6})/);
    expect(codeMatch).toBeTruthy();

    const verified = await service.verifyRegisterOtp({
      email: 'ahmed@test.local',
      code: codeMatch[1],
    });
    expect(verified.user.email).toBe('ahmed@test.local');
    expect(verified.user.full_name).toBe('Ahmed Ali');
    expect(verified.access_token).toBeTruthy();
    expect(verified.refresh_token).toBeTruthy();

    // Verified email cannot be registered again
    await expect(
      service.register({
        full_name: 'Other User',
        email: 'ahmed@test.local',
        password: 'Password123!',
      })
    ).rejects.toMatchObject({ statusCode: 409, code: 'EMAIL_EXISTS' });

    const rotated = await service.refresh({ refresh_token: verified.refresh_token });
    expect(rotated.refresh_token).not.toBe(verified.refresh_token);

    // Reusing old refresh token must fail with 401
    await expect(service.refresh({ refresh_token: verified.refresh_token })).rejects.toMatchObject({
      statusCode: 401,
    });
  });

  it('blocks changing role after a profile already exists (409)', async () => {
    const usersService = createUsersService({
      repo: {
        hasAnyRoleProfile: async () => true,
        updateUserRole: vi.fn(),
      },
    });
    await expect(usersService.setRole('u-1', ROLES.DOCTOR)).rejects.toMatchObject({
      statusCode: 409,
    });
  });

  it('retries share_code collision when creating patient profile', async () => {
    let attempts = 0;
    const codes = ['111111', '222222'];
    const profilesService = createProfilesService({
      runTransaction: fakeTransaction,
      shareCodeFn: () => codes[attempts++],
      repo: {
        findPatientProfile: async () => null,
        updateUserBasicInfo: async (_id, data) => ({ full_name: data.full_name }),
        upsertPatientProfile: async (_id, data) => {
          if (data.share_code === '111111') {
            const err = new Error('dup');
            err.code = '23505';
            err.constraint = 'patient_profiles_share_code_key';
            throw err;
          }
          return { user_id: 'p-1', ...data };
        },
      },
    });

    const res = await profilesService.upsertPatientProfile('p-1', {
      full_name: 'Ahmed',
      dob: '1990-05-14',
      height_cm: 175,
      weight_kg: 76,
    });
    expect(res.share_code).toBe('222222');
    expect(res.invite_link).toBe('fis7etk://link?code=222222');
  });

  it('handles invalid code (404), approval default permissions, and notifications in linksService', async () => {
    const notifyUser = vi.fn(async () => {});
    const insertPatientLink = vi.fn(async (d) => ({ id: 'link-1', ...d }));

    const linksService = createLinksService({
      runTransaction: fakeTransaction,
      notifyUser,
      repo: {
        hasRequesterProfile: async () => true,
        findPatientByShareCode: async (code) =>
          code === '482915' ? { patient_id: 'p-1', full_name: 'Ahmed' } : null,
        findActiveLink: async () => null,
        findPendingRequest: async () => null,
        createLinkRequest: async (d) => ({ id: 'req-1', ...d }),
        findLinkRequestByIdForPatient: async () => ({
          id: 'req-1',
          patient_id: 'p-1',
          requester_id: 'cg-1',
          requester_role: ROLES.CAREGIVER,
          status: 'pending',
        }),
        updateLinkRequestStatus: async () => ({}),
        insertPatientLink,
      },
    });

    await expect(
      linksService.requestAccess({ id: 'cg-1', role: ROLES.CAREGIVER, full_name: 'Mona' }, '999999')
    ).rejects.toMatchObject({ statusCode: 404, code: 'INVALID_SHARE_CODE' });

    const sent = await linksService.requestAccess(
      { id: 'cg-1', role: ROLES.CAREGIVER, full_name: 'Mona' },
      '482915'
    );
    expect(sent).toEqual({ status: 'sent', request_id: 'req-1' });
    expect(notifyUser).toHaveBeenCalledTimes(1);

    const approved = await linksService.respondToRequest(
      { id: 'p-1', full_name: 'Ahmed' },
      'req-1',
      true
    );
    expect(approved).toEqual({ status: 'approved', link_id: 'link-1' });
    expect(insertPatientLink).toHaveBeenCalledWith(
      expect.objectContaining({ permissions_json: DEFAULT_PERMISSIONS }),
      expect.anything()
    );
    expect(notifyUser).toHaveBeenCalledTimes(2);
  });

  it('sends 6-digit OTP via email on login and exchanges valid OTP once for JWT tokens', async () => {
    const sendEmailFn = vi.fn(async () => ({ delivered: true }));
    const loginOtps = [];
    const bcrypt = await import('bcryptjs');
    const passwordHash = await bcrypt.default.hash('Password123!', 10);
    const fakeUser = {
      id: 'u-1',
      email: 'ahmed@test.local',
      password_hash: passwordHash,
      role: ROLES.PATIENT,
      full_name: 'Ahmed Ali',
      language: 'en',
      timezone: 'Africa/Cairo',
    };

    const service = createAuthService({
      sendEmailFn,
      runTransaction: fakeTransaction,
      repo: {
        findUserByEmail: async (e) => (e === fakeUser.email ? fakeUser : null),
        invalidatePendingLoginOtps: vi.fn(async () => {
          for (const o of loginOtps) {
            if (!o.used_at) o.used_at = new Date();
          }
        }),
        insertLoginOtp: vi.fn(async (row) => {
          const rec = { id: `otp-${loginOtps.length + 1}`, used_at: null, ...row };
          loginOtps.push(rec);
          return rec;
        }),
        findValidLoginOtp: vi.fn(async (_uid, hash) => {
          return loginOtps.find((o) => o.token_hash === hash && !o.used_at) || null;
        }),
        markLoginOtpUsed: vi.fn(async (id) => {
          const o = loginOtps.find((x) => x.id === id);
          if (o) o.used_at = new Date();
        }),
        insertRefreshToken: vi.fn(async (row) => row),
      },
    });

    await expect(
      service.login({ email: 'ahmed@test.local', password: 'WrongPassword!' })
    ).rejects.toMatchObject({ statusCode: 401 });

    const loginRes = await service.login({ email: 'ahmed@test.local', password: 'Password123!' });
    expect(loginRes.otp_required).toBe(true);
    expect(loginRes.email).toBe('ahmed@test.local');
    expect(loginRes.expires_in_seconds).toBe(600);
    expect(sendEmailFn).toHaveBeenCalledTimes(1);
    const match = sendEmailFn.mock.calls[0][0].text.match(/(\d{6})/);
    expect(match).toBeTruthy();
    const sentCode = match[1];

    await expect(
      service.verifyLoginOtp({ email: 'ahmed@test.local', code: '000000' })
    ).rejects.toMatchObject({ statusCode: 401 });

    const tokens = await service.verifyLoginOtp({ email: 'ahmed@test.local', code: sentCode });
    expect(tokens.user.email).toBe('ahmed@test.local');
    expect(tokens.access_token).toBeTruthy();
    expect(tokens.refresh_token).toBeTruthy();

    await expect(
      service.verifyLoginOtp({ email: 'ahmed@test.local', code: sentCode })
    ).rejects.toMatchObject({ statusCode: 401 });
  });

  it('sends 6-digit OTP via email adapter on forgotPassword', async () => {
    const sendEmailFn = vi.fn(async () => ({ delivered: true }));
    const insertPasswordResetToken = vi.fn(async (d) => ({ id: 'prt-1', ...d }));
    const service = createAuthService({
      sendEmailFn,
      repo: {
        findUserByEmail: async () => ({ id: 'u-1', email: 'ahmed@test.local' }),
        insertPasswordResetToken,
      },
    });

    const res = await service.forgotPassword({ email: 'ahmed@test.local' });
    expect(res.message).toBe('Password reset code sent.');
    expect(insertPasswordResetToken).toHaveBeenCalledTimes(1);
    expect(sendEmailFn).toHaveBeenCalledWith(
      expect.objectContaining({
        to: 'ahmed@test.local',
        subject: 'FiS7etk Password Reset Code',
        text: expect.stringMatching(/\d{6}/),
      })
    );
  });

  it('blocks link requests from Doctors/Caregivers without a completed profile (400)', async () => {
    const linksService = createLinksService({
      runTransaction: fakeTransaction,
      repo: {
        hasRequesterProfile: async () => false,
      },
    });

    await expect(
      linksService.requestAccess({ id: 'doc-1', role: ROLES.DOCTOR, full_name: 'Dr. X' }, '482915')
    ).rejects.toMatchObject({ statusCode: 400 });
  });
});
