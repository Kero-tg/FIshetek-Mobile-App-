import { asyncHandler } from '../../utils/asyncHandler.js';
import { doctorService } from './doctor.service.js';

export function createDoctorController(service = doctorService) {
  return {
    listPatients: asyncHandler(async (req, res) => {
      const result = await service.listPatients(req.user.id, req.validated.query);
      res.status(200).json(result);
    }),

    getPlan: asyncHandler(async (req, res) => {
      const result = await service.getPlan(req.validated.params.id);
      res.status(200).json(result);
    }),

    updatePlan: asyncHandler(async (req, res) => {
      const result = await service.updatePlan(
        req.user,
        req.validated.params.id,
        req.validated.body
      );
      res.status(200).json(result);
    }),

    addMedication: asyncHandler(async (req, res) => {
      const result = await service.addPatientMedication(
        req.user,
        req.validated.params.id,
        req.validated.body
      );
      res.status(201).json(result);
    }),

    updateMedication: asyncHandler(async (req, res) => {
      const result = await service.updatePatientMedication(
        req.user,
        req.validated.params.id,
        req.validated.params.medId,
        req.validated.body
      );
      res.status(200).json(result);
    }),
  };
}

export const doctorController = createDoctorController();
