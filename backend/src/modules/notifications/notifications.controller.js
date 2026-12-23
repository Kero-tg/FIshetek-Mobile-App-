import { asyncHandler } from '../../utils/asyncHandler.js';
import { notificationsService } from './notifications.service.js';

export function createNotificationsController(service = notificationsService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listForUser(req.user.id, req.validated.query);
      res.status(200).json(result);
    }),

    readAll: asyncHandler(async (req, res) => {
      const result = await service.markAllRead(req.user.id);
      res.status(200).json(result);
    }),
  };
}

export const notificationsController = createNotificationsController();
