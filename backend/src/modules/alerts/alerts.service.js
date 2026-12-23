import { ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import * as alertsRepo from './alerts.repository.js';

export function createAlertsService({ repo = alertsRepo } = {}) {
  return {
    async listAlerts(user, query) {
      const { page, limit, offset } = parsePagination(query);

      if (user.role === ROLES.PATIENT) {
        const { rows, total } = await repo.listAlertsForPatient(user.id, {
          severity: query.severity,
          limit,
          offset,
        });
        return formatPaginated(rows, total, page, limit);
      }

      const { rows, total } = await repo.listAlertsForLinkedUser(user.id, {
        patientId: query.patient_id || null,
        severity: query.severity || null,
        limit,
        offset,
      });
      return formatPaginated(rows, total, page, limit);
    },

    async dismissAlert(patientId, alertId) {
      const updated = await repo.dismissAlertByPatient(alertId, patientId);
      if (!updated) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Alert not found');
      }
      return { acknowledged_at: updated.patient_acknowledged_at };
    },
  };
}

export const alertsService = createAlertsService();
