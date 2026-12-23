import { describe, expect, it } from 'vitest';
import request from 'supertest';
import app from '../../src/app.js';

describe('Full API Route Wiring & Auth/Validation Gate', () => {
  const protectedRoutes = [
    ['get', '/api/v1/auth/me'],
    ['post', '/api/v1/auth/logout'],
    ['post', '/api/v1/users/role'],
    ['patch', '/api/v1/users/preferences'],
    ['post', '/api/v1/users/push-token'],
    ['delete', '/api/v1/users/push-token'],
    ['put', '/api/v1/patients/profile'],
    ['put', '/api/v1/patients/conditions'],
    ['put', '/api/v1/caregivers/profile'],
    ['put', '/api/v1/doctors/profile'],
    ['post', '/api/v1/links/request'],
    ['get', '/api/v1/links/requests'],
    ['post', '/api/v1/links/requests/11111111-1111-4111-8111-111111111111/respond'],
    ['get', '/api/v1/sharing/permissions'],
    ['patch', '/api/v1/sharing/permissions'],
    ['delete', '/api/v1/links/11111111-1111-4111-8111-111111111111'],
    ['get', '/api/v1/caregiver/patients'],
    ['get', '/api/v1/vitals'],
    ['post', '/api/v1/vitals'],
    ['get', '/api/v1/devices'],
    ['post', '/api/v1/devices'],
    ['post', '/api/v1/devices/11111111-1111-4111-8111-111111111111/sync'],
    ['get', '/api/v1/medications'],
    ['post', '/api/v1/medications'],
    ['post', '/api/v1/medications/11111111-1111-4111-8111-111111111111/log'],
    ['delete', '/api/v1/medications/11111111-1111-4111-8111-111111111111'],
    ['get', '/api/v1/checkins/questions'],
    ['get', '/api/v1/checkins'],
    ['post', '/api/v1/checkins'],
    ['get', '/api/v1/symptoms'],
    ['post', '/api/v1/symptoms'],
    ['get', '/api/v1/lifestyle'],
    ['post', '/api/v1/lifestyle/meals'],
    ['post', '/api/v1/lifestyle/activity'],
    ['get', '/api/v1/alerts'],
    ['post', '/api/v1/alerts/11111111-1111-4111-8111-111111111111/dismiss'],
    ['get', '/api/v1/notifications'],
    ['post', '/api/v1/notifications/read-all'],
    ['get', '/api/v1/doctor/patients'],
    ['get', '/api/v1/patients/11111111-1111-4111-8111-111111111111/plan'],
    ['put', '/api/v1/patients/11111111-1111-4111-8111-111111111111/plan'],
    ['post', '/api/v1/patients/11111111-1111-4111-8111-111111111111/medications'],
    [
      'put',
      '/api/v1/patients/11111111-1111-4111-8111-111111111111/medications/22222222-2222-4222-8222-222222222222',
    ],
    ['get', '/api/v1/patients/11111111-1111-4111-8111-111111111111/reports'],
    ['post', '/api/v1/patients/11111111-1111-4111-8111-111111111111/reports/export'],
    ['get', '/api/v1/reports/exports/abcdef1234567890'],
    ['post', '/api/v1/ai/chat'],
    ['get', '/api/v1/ai/history'],
    ['get', '/api/v1/rewards'],
    ['post', '/api/v1/rewards/redeem'],
  ];

  it('mounts all 50 protected routes and enforces 401 without bearer token', async () => {
    for (const [method, path] of protectedRoutes) {
      const res = await request(app)[method](path).send({});
      expect(res.status, `${method.toUpperCase()} ${path}`).toBe(401);
      expect(res.body.error.code).toBe('UNAUTHORIZED');
    }
  });

  it('validates public auth endpoints with 422 on invalid payloads', async () => {
    const cases = [
      ['/api/v1/auth/register', {}],
      ['/api/v1/auth/register/verify-otp', { email: 'bad', code: '12' }],
      ['/api/v1/auth/login', { email: 'bad' }],
      ['/api/v1/auth/login/verify-otp', { email: 'bad', code: '12' }],
      ['/api/v1/auth/google', {}],
      ['/api/v1/auth/refresh', {}],
      ['/api/v1/auth/forgot-password', { email: 'bad' }],
      ['/api/v1/auth/reset-password', { email: 'bad', code: '1', new_password: '1' }],
    ];

    for (const [path, payload] of cases) {
      const res = await request(app).post(path).send(payload);
      expect(res.status, `POST ${path}`).toBe(422);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    }
  });
});
