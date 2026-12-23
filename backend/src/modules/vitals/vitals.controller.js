import { asyncHandler } from '../../utils/asyncHandler.js';
import { vitalsService } from './vitals.service.js';

export function createVitalsController(service = vitalsService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listVitals(req.user, req.validated.query, req.patientLink);
      res.status(200).json(result);
    }),

    create: asyncHandler(async (req, res) => {
      const result = await service.logVital(req.user, req.validated.body);
      res.status(201).json(result);
    }),
  };
}

export const vitalsController = createVitalsController();
