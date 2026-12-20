import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { symptomsController } from './symptoms.controller.js';
import { createSymptomSchema, listSymptomsSchema } from './symptoms.validator.js';

const router = Router();

router.get(
  '/',
  authGuard,
  validate(listSymptomsSchema),
  consentGuard({ category: 'symptoms_and_meals', mode: 'read' }),
  symptomsController.list
);

router.post(
  '/',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createSymptomSchema),
  symptomsController.create
);

export default router;
