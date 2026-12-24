import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import { errorHandler } from '../../src/middleware/errorHandler.js';
import { AppError } from '../../src/utils/appError.js';

function invokeErrorHandler(err) {
  let statusCode = null;
  let body = null;
  const res = {
    status(code) {
      statusCode = code;
      return this;
    },
    json(payload) {
      body = payload;
      return this;
    },
  };
  errorHandler(err, {}, res, () => {});
  return { statusCode, body };
}

describe('errorHandler middleware', () => {
  it('formats AppError into unified JSON envelope', () => {
    const { statusCode, body } = invokeErrorHandler(
      new AppError(409, 'INSUFFICIENT_POINTS', 'Not enough points')
    );
    expect(statusCode).toBe(409);
    expect(body).toEqual({
      error: { code: 'INSUFFICIENT_POINTS', message: 'Not enough points', details: [] },
    });
  });

  it('maps ZodError to 422 VALIDATION_ERROR with field details', () => {
    const schema = z.object({ value_primary: z.number().min(20) });
    const parsed = schema.safeParse({ value_primary: 5 });
    const { statusCode, body } = invokeErrorHandler(parsed.error);
    expect(statusCode).toBe(422);
    expect(body.error.code).toBe('VALIDATION_ERROR');
    expect(body.error.details[0].field).toBe('value_primary');
  });

  it('maps PostgreSQL error codes (23505, 22P02, 23514) cleanly', () => {
    const dupEmail = invokeErrorHandler({
      code: '23505',
      constraint: 'users_email_key',
    });
    expect(dupEmail.statusCode).toBe(409);
    expect(dupEmail.body.error.code).toBe('EMAIL_EXISTS');

    const dupCheckin = invokeErrorHandler({
      code: '23505',
      constraint: 'daily_checkins_patient_id_checkin_date_key',
    });
    expect(dupCheckin.statusCode).toBe(409);
    expect(dupCheckin.body.error.code).toBe('DUPLICATE_CHECKIN');

    const badUuid = invokeErrorHandler({ code: '22P02' });
    expect(badUuid.statusCode).toBe(400);
    expect(badUuid.body.error.code).toBe('BAD_REQUEST');

    const checkViolation = invokeErrorHandler({ code: '23514' });
    expect(checkViolation.statusCode).toBe(422);
    expect(checkViolation.body.error.code).toBe('VALIDATION_ERROR');
  });

  it('maps oversized JSON payloads (413) cleanly to BAD_REQUEST', () => {
    const { statusCode, body } = invokeErrorHandler({
      type: 'entity.too.large',
      statusCode: 413,
    });
    expect(statusCode).toBe(413);
    expect(body).toEqual({
      error: {
        code: 'BAD_REQUEST',
        message: 'Request payload exceeds the 1 MB limit',
        details: [],
      },
    });
  });
});
