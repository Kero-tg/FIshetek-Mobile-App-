import { PERMISSION_VALUES, ROLES } from '../constants/enums.js';
import { ERROR_CODES } from '../constants/errorCodes.js';
import { pool } from '../db/pool.js';
import { AppError } from '../utils/appError.js';

async function defaultFindActiveLink(patientId, linkedUserId) {
  const { rows } = await pool.query(
    `SELECT id, patient_id, linked_user_id, linked_role, permissions_json
     FROM patient_links
     WHERE patient_id = $1
       AND linked_user_id = $2
       AND revoked_at IS NULL
     LIMIT 1`,
    [patientId, linkedUserId]
  );
  return rows[0] || null;
}

function resolveTargetPatientId(req) {
  return (
    req.validated?.params?.id ||
    req.params?.id ||
    req.validated?.query?.patient_id ||
    req.query?.patient_id ||
    null
  );
}

/**
 * Enforces patient consent, Caregiver read-only, Doctor write boundaries,
 * and strict "Ask first" == "Not shared" (403) rules.
 * @param {{
 *   category?: string | null,
 *   mode?: 'read' | 'write' | 'doctor_write',
 *   optionalPatientId?: boolean,
 *   findLinkFn?: (patientId: string, linkedUserId: string) => Promise<object|null>
 * }} [options]
 */
export function consentGuard(options = {}) {
  const {
    category = null,
    mode = 'read',
    optionalPatientId = false,
    findLinkFn = defaultFindActiveLink,
  } = options;

  return async (req, _res, next) => {
    try {
      if (!req.user) {
        throw new AppError(401, ERROR_CODES.UNAUTHORIZED, 'Authentication required');
      }

      const requestedPatientId = resolveTargetPatientId(req);

      if (req.user.role === ROLES.PATIENT) {
        if (mode === 'doctor_write') {
          throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Only a linked Doctor can perform this action');
        }
        if (requestedPatientId && requestedPatientId !== req.user.id) {
          throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Cannot access another patient record');
        }
        req.targetPatientId = req.user.id;
        return next();
      }

      if (req.user.role !== ROLES.CAREGIVER && req.user.role !== ROLES.DOCTOR) {
        throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Role is not authorized');
      }

      if (!requestedPatientId) {
        if (optionalPatientId && mode === 'read') {
          req.targetPatientId = null;
          req.linkedPatientScope = true;
          return next();
        }
        throw new AppError(422, ERROR_CODES.VALIDATION_ERROR, 'patient_id is required', [
          { field: 'patient_id', issue: 'Must specify target patient ID' },
        ]);
      }

      if (mode === 'write' || mode === 'doctor_write') {
        if (req.user.role === ROLES.CAREGIVER) {
          throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Caregivers have read-only access');
        }
        if (mode !== 'doctor_write') {
          throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Doctors cannot modify this patient record');
        }
      }

      const link = await findLinkFn(requestedPatientId, req.user.id);
      if (!link) {
        throw new AppError(403, ERROR_CODES.CONSENT_DENIED, 'No active consent link for this patient');
      }

      if (mode === 'read' && category) {
        const permission = link.permissions_json?.[category];
        if (permission !== PERMISSION_VALUES.ALLOWED) {
          throw new AppError(
            403,
            ERROR_CODES.CONSENT_DENIED,
            `Access to ${category} is not permitted`
          );
        }
      }

      req.targetPatientId = requestedPatientId;
      req.patientLink = link;
      return next();
    } catch (err) {
      return next(err);
    }
  };
}
