import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { alertsController } from './alerts.controller.js';
import { dismissAlertSchema, listAlertsSchema } from './alerts.validator.js';

const router = Router();

router.get(
  '/',
  authGuard,
  validate(listAlertsSchema),
  consentGuard({ mode: 'read', optionalPatientId: true }),
  alertsController.list
);

router.post(
  '/:id/dismiss',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(dismissAlertSchema),
  alertsController.dismiss
);

export default router;
