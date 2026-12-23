import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { medicationsController } from './medications.controller.js';
import {
  createMedicationSchema,
  deleteMedicationSchema,
  listMedicationsSchema,
  logDoseSchema,
} from './medications.validator.js';

const router = Router();

router.get(
  '/',
  authGuard,
  validate(listMedicationsSchema),
  consentGuard({ category: 'medication_data', mode: 'read' }),
  medicationsController.list
);

router.post(
  '/',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createMedicationSchema),
  medicationsController.create
);

router.post(
  '/:id/log',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(logDoseSchema),
  medicationsController.logDose
);

router.delete(
  '/:id',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(deleteMedicationSchema),
  medicationsController.remove
);

export default router;
