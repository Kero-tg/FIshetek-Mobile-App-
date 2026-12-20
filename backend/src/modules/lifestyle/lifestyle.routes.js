import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { lifestyleController } from './lifestyle.controller.js';
import {
  createActivitySchema,
  createMealSchema,
  getLifestyleSchema,
} from './lifestyle.validator.js';

const router = Router();

router.get(
  '/',
  authGuard,
  validate(getLifestyleSchema),
  consentGuard({ category: 'symptoms_and_meals', mode: 'read' }),
  lifestyleController.summary
);

router.post(
  '/meals',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createMealSchema),
  lifestyleController.createMeal
);

router.post(
  '/activity',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(createActivitySchema),
  lifestyleController.createActivity
);

export default router;
