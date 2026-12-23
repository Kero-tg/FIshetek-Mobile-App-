import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { vitalsController } from './vitals.controller.js';
import { createVitalSchema, listVitalsSchema } from './vitals.validator.js';

const router = Router();

router.get(
  '/',
  authGuard,
  validate(listVitalsSchema),
  consentGuard({ mode: 'read' }),
  vitalsController.list
);

router.post(
  '/',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createVitalSchema),
  vitalsController.create
);

export default router;
