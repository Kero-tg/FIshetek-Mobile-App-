import { asyncHandler } from '../../utils/asyncHandler.js';
import { symptomsService } from './symptoms.service.js';

export function createSymptomsController(service = symptomsService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listSymptoms(req.user, req.validated.query);
      res.status(200).json(result);
    }),

    create: asyncHandler(async (req, res) => {
      const result = await service.logSymptoms(req.user, req.validated.body);
      res.status(201).json(result);
    }),
  };
}

export const symptomsController = createSymptomsController();
