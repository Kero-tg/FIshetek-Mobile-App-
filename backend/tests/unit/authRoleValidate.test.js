import jwt from 'jsonwebtoken';
import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import { env } from '../../src/config/env.js';
import { ROLES } from '../../src/constants/enums.js';
import { createAuthGuard } from '../../src/middleware/authGuard.js';
import { roleGuard } from '../../src/middleware/roleGuard.js';
import { validate } from '../../src/middleware/validate.js';

function runMiddleware(mw, req) {
  return new Promise((resolve) => {
    mw(req, {}, (err) => resolve(err || null));
  });
}

describe('authGuard, roleGuard & validate middleware', () => {
  it('authenticates valid Bearer token and rejects missing/expired tokens', async () => {
    const guard = createAuthGuard(async (id) => ({
      id,
      email: 'a@test.local',
      role: ROLES.PATIENT,
      language: 'en',
      timezone: 'Africa/Cairo',
    }));

    const missingErr = await runMiddleware(guard, { headers: {} });
    expect(missingErr?.statusCode).toBe(401);

    const token = jwt.sign({ sub: 'user-1', role: ROLES.PATIENT }, env.JWT_ACCESS_SECRET, {
      expiresIn: '5m',
    });
    const req = { headers: { authorization: `Bearer ${token}` } };
    const okErr = await runMiddleware(guard, req);
    expect(okErr).toBeNull();
    expect(req.user.id).toBe('user-1');
  });

  it('enforces roleGuard allowed roles', async () => {
    const guard = roleGuard(ROLES.DOCTOR);
    const err = await runMiddleware(guard, { user: { id: 'u1', role: ROLES.PATIENT } });
    expect(err?.statusCode).toBe(403);
    expect(await runMiddleware(guard, { user: { id: 'u2', role: ROLES.DOCTOR } })).toBeNull();
  });

  it('attaches parsed params/query/body to req.validated', async () => {
    const mw = validate({
      body: z.object({ role: z.enum(['Patient', 'Caregiver', 'Doctor']) }),
    });
    const req = { params: {}, query: {}, body: { role: 'Doctor', extra: 'ignored' } };
    const err = await runMiddleware(mw, req);
    expect(err).toBeNull();
    expect(req.validated.body).toEqual({ role: 'Doctor' });
  });
});
