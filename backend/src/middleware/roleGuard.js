import { ERROR_CODES } from '../constants/errorCodes.js';
import { AppError } from '../utils/appError.js';

/**
 * Restricts route access to authenticated users holding one of the allowed roles.
 * @param {...string} allowedRoles
 */
export function roleGuard(...allowedRoles) {
  return (req, _res, next) => {
    if (!req.user) {
      return next(new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Authentication required'));
    }
    if (!req.user.role || !allowedRoles.includes(req.user.role)) {
      return next(
        new AppError(403, ERROR_CODES.FORBIDDEN, 'Insufficient role permissions for this resource')
      );
    }
    return next();
  };
}
