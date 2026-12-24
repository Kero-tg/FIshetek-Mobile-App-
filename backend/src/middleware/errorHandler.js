import { env } from '../config/env.js';
import { ERROR_CODES } from '../constants/errorCodes.js';
import { AppError } from '../utils/appError.js';

const PG_UNIQUE_CODE_MAP = {
  users_email_key: ERROR_CODES.EMAIL_EXISTS,
  daily_checkins_patient_id_checkin_date_key: ERROR_CODES.DUPLICATE_CHECKIN,
};

/**
 * Normalizes Zod, PostgreSQL, JSON parse, and AppError failures into the unified error JSON envelope.
 */
export function errorHandler(err, _req, res, _next) {
  if (err instanceof AppError) {
    return res.status(err.statusCode).json({
      error: {
        code: err.code,
        message: err.message,
        details: err.details || [],
      },
    });
  }

  if (err?.name === 'ZodError') {
    const details = (err.issues || []).map((issue) => ({
      field: issue.path.join('.') || 'body',
      issue: issue.message,
    }));
    return res.status(422).json({
      error: {
        code: ERROR_CODES.VALIDATION_ERROR,
        message: 'Validation failed',
        details,
      },
    });
  }

  if (err?.type === 'entity.parse.failed') {
    return res.status(400).json({
      error: {
        code: ERROR_CODES.BAD_REQUEST,
        message: 'Malformed JSON request body',
        details: [],
      },
    });
  }

  if (err?.type === 'entity.too.large' || err?.statusCode === 413) {
    return res.status(413).json({
      error: {
        code: ERROR_CODES.BAD_REQUEST,
        message: 'Request payload exceeds the 1 MB limit',
        details: [],
      },
    });
  }

  if (err?.code === '23505') {
    const mappedCode = PG_UNIQUE_CODE_MAP[err.constraint] || ERROR_CODES.CONFLICT;
    return res.status(409).json({
      error: {
        code: mappedCode,
        message: 'Resource already exists',
        details: [],
      },
    });
  }

  if (err?.code === '23503' || err?.code === '22P02') {
    return res.status(400).json({
      error: {
        code: ERROR_CODES.BAD_REQUEST,
        message: 'Invalid reference or identifier format',
        details: [],
      },
    });
  }

  if (err?.code === '23514') {
    return res.status(422).json({
      error: {
        code: ERROR_CODES.VALIDATION_ERROR,
        message: 'Value violates database constraints',
        details: [],
      },
    });
  }

  const status = err?.statusCode || 500;
  return res.status(status).json({
    error: {
      code: ERROR_CODES.INTERNAL_ERROR,
      message:
        env.NODE_ENV === 'production'
          ? 'Internal server error'
          : err?.message || 'Internal server error',
      details: [],
    },
  });
}
