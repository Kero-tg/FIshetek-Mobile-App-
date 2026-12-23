import { asyncHandler } from '../../utils/asyncHandler.js';
import { alertsService } from './alerts.service.js';

export function createAlertsController(service = alertsService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listAlerts(req.user, req.validated.query);
      res.status(200).json(result);
    }),

    dismiss: asyncHandler(async (req, res) => {
      const result = await service.dismissAlert(req.user.id, req.validated.params.id);
      res.status(200).json(result);
    }),
  };
}

export const alertsController = createAlertsController();
