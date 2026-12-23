import { asyncHandler } from '../../utils/asyncHandler.js';
import { usersService } from './users.service.js';

export function createUsersController(service = usersService) {
  return {
    setRole: asyncHandler(async (req, res) => {
      const result = await service.setRole(req.user.id, req.validated.body.role);
      res.status(200).json(result);
    }),

    updatePreferences: asyncHandler(async (req, res) => {
      const result = await service.updatePreferences(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    registerPushToken: asyncHandler(async (req, res) => {
      const result = await service.registerPushToken(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    removePushToken: asyncHandler(async (req, res) => {
      const result = await service.removePushToken(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),
  };
}

export const usersController = createUsersController();
