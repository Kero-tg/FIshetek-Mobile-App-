import rateLimit from 'express-rate-limit';
import { env } from '../config/env.js';
import { ERROR_CODES } from '../constants/errorCodes.js';

function createJsonLimiter({ windowMs, max, message, skipInTest = true }) {
  return rateLimit({
    windowMs,
    max,
    standardHeaders: true,
    legacyHeaders: false,
    skip: () => skipInTest && env.NODE_ENV === 'test',
    keyGenerator: (req) => req.user?.id || req.ip,
    handler: (_req, res) => {
      res.status(429).json({
        error: {
          code: ERROR_CODES.RATE_LIMIT_EXCEEDED,
          message,
          details: [],
        },
      });
    },
  });
}

export const authRateLimiter = createJsonLimiter({
  windowMs: 15 * 60 * 1000,
  max: 30,
  message: 'Too many authentication attempts, please try again later.',
});

export const aiRateLimiter = createJsonLimiter({
  windowMs: 15 * 60 * 1000,
  max: 20,
  message: 'Too many AI assistant requests, please wait before sending more.',
});
