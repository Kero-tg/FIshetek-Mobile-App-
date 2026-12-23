import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { checkinsController } from './checkins.controller.js';
import { createCheckinSchema, listCheckinsSchema } from './checkins.validator.js';

const router = Router();

router.get('/questions', authGuard, roleGuard(ROLES.PATIENT), checkinsController.questions);

router.get(
  '/',
  authGuard,
  validate(listCheckinsSchema),
  consentGuard({ category: 'symptoms_and_meals', mode: 'read' }),
  checkinsController.list
);

router.post(
  '/',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createCheckinSchema),
  checkinsController.submit
);

export default router;
