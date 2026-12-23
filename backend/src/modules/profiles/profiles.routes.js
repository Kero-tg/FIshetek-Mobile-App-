import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { profilesController } from './profiles.controller.js';
import {
  caregiverProfileSchema,
  doctorProfileSchema,
  patientConditionsSchema,
  patientProfileSchema,
} from './profiles.validator.js';

const router = Router();

router.put(
  '/patients/profile',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(patientProfileSchema),
  profilesController.upsertPatient
);

router.put(
  '/patients/conditions',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(patientConditionsSchema),
  profilesController.updateConditions
);

router.put(
  '/caregivers/profile',
  authGuard,
  roleGuard(ROLES.CAREGIVER),
  validate(caregiverProfileSchema),
  profilesController.upsertCaregiver
);

router.put(
  '/doctors/profile',
  authGuard,
  roleGuard(ROLES.DOCTOR),
  validate(doctorProfileSchema),
  profilesController.upsertDoctor
);

export default router;
