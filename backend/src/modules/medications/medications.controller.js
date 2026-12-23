import { asyncHandler } from '../../utils/asyncHandler.js';
import { medicationsService } from './medications.service.js';

export function createMedicationsController(service = medicationsService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listMedications(req.user, req.validated.query);
      res.status(200).json(result);
    }),

    create: asyncHandler(async (req, res) => {
      const result = await service.createMedication(req.user, req.validated.body);
      res.status(201).json(result);
    }),

    logDose: asyncHandler(async (req, res) => {
      const result = await service.logDose(
        req.user,
        req.validated.params.id,
        req.validated.body
      );
      res.status(200).json(result);
    }),

    remove: asyncHandler(async (req, res) => {
      const result = await service.deactivateMedication(req.user.id, req.validated.params.id);
      res.status(200).json(result);
    }),
  };
}

export const medicationsController = createMedicationsController();
