import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { doctorController } from './doctor.controller.js';
import {
  doctorCreateMedSchema,
  doctorUpdateMedSchema,
  listDoctorPatientsSchema,
  patientIdParamSchema,
  updatePlanSchema,
} from './doctor.validator.js';

const router = Router();

router.get(
  '/doctor/patients',
  authGuard,
  roleGuard(ROLES.DOCTOR),
  validate(listDoctorPatientsSchema),
  doctorController.listPatients
);

router.get(
  '/patients/:id/plan',
  authGuard,
  validate(patientIdParamSchema),
  consentGuard({ mode: 'read' }),
  doctorController.getPlan
);

router.put(
  '/patients/:id/plan',
  authGuard,
  roleGuard(ROLES.DOCTOR),
  validate(updatePlanSchema),
  consentGuard({ mode: 'doctor_write' }),
  doctorController.updatePlan
);

router.post(
  '/patients/:id/medications',
  authGuard,
  roleGuard(ROLES.DOCTOR),
  validate(doctorCreateMedSchema),
  consentGuard({ mode: 'doctor_write' }),
  doctorController.addMedication
);

router.put(
  '/patients/:id/medications/:medId',
  authGuard,
  roleGuard(ROLES.DOCTOR),
  validate(doctorUpdateMedSchema),
  consentGuard({ mode: 'doctor_write' }),
  doctorController.updateMedication
);

export default router;
