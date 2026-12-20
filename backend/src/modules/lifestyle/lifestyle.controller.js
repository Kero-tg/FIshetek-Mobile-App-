import { asyncHandler } from '../../utils/asyncHandler.js';
import { lifestyleService } from './lifestyle.service.js';

export function createLifestyleController(service = lifestyleService) {
  return {
    summary: asyncHandler(async (req, res) => {
      const result = await service.getSummary(req.user, req.validated.query);
      res.status(200).json(result);
    }),

    createMeal: asyncHandler(async (req, res) => {
      const result = await service.logMeal(req.user, req.validated.body);
      res.status(201).json(result);
    }),

    createActivity: asyncHandler(async (req, res) => {
      const result = await service.logActivity(req.user, req.validated.body);
      res.status(201).json(result);
    }),
  };
}

export const lifestyleController = createLifestyleController();
