import { Router } from 'express';
import { authGuard } from '../../middleware/authGuard.js';
import { validate } from '../../middleware/validate.js';
import { usersController } from './users.controller.js';
import {
  deletePushTokenSchema,
  registerPushTokenSchema,
  setRoleSchema,
  updatePreferencesSchema,
} from './users.validator.js';

const router = Router();

router.post('/role', authGuard, validate(setRoleSchema), usersController.setRole);
router.patch('/preferences', authGuard, validate(updatePreferencesSchema), usersController.updatePreferences);
router.post('/push-token', authGuard, validate(registerPushTokenSchema), usersController.registerPushToken);
router.delete('/push-token', authGuard, validate(deletePushTokenSchema), usersController.removePushToken);

export default router;
