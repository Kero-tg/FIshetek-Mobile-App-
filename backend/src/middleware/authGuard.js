import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { ERROR_CODES } from '../constants/errorCodes.js';
import { pool } from '../db/pool.js';
import { AppError } from '../utils/appError.js';

async function defaultFindUserById(userId) {
  const { rows } = await pool.query(
    `SELECT id, email, role, full_name, language, timezone
     FROM users
     WHERE id = $1`,
    [userId]
  );
  return rows[0] || null;
}

/**
 * Factory for JWT Bearer authentication middleware.
 * @param {(userId: string) => Promise<object|null>} [findUserFn]
 */
export function createAuthGuard(findUserFn = defaultFindUserById) {
  return async (req, _res, next) => {
    try {
      const header = req.headers.authorization || '';
      if (!header.startsWith('Bearer ')) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Missing bearer access token');
      }

      const token = header.slice(7).trim();
      let payload;
      try {
        payload = jwt.verify(token, env.JWT_ACCESS_SECRET);
      } catch {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid or expired access token');
      }

      if (!payload?.sub) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Invalid access token payload');
      }

      const user = await findUserFn(payload.sub);
      if (!user) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Authenticated user not found');
      }

      req.user = user;
      next();
    } catch (err) {
      next(err);
    }
  };
}

export const authGuard = createAuthGuard();
