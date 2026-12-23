import { asyncHandler } from '../../utils/asyncHandler.js';
import { profilesService } from './profiles.service.js';

export function createProfilesController(service = profilesService) {
  return {
    upsertPatient: asyncHandler(async (req, res) => {
      const result = await service.upsertPatientProfile(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    updateConditions: asyncHandler(async (req, res) => {
      const result = await service.updatePatientConditions(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    upsertCaregiver: asyncHandler(async (req, res) => {
      const result = await service.upsertCaregiverProfile(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    upsertDoctor: asyncHandler(async (req, res) => {
      const result = await service.upsertDoctorProfile(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),
  };
}

export const profilesController = createProfilesController();
