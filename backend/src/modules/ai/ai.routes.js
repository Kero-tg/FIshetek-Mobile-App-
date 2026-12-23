import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { aiRateLimiter } from '../../middleware/rateLimiter.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { aiController } from './ai.controller.js';
import { aiChatSchema, aiHistorySchema } from './ai.validator.js';

const router = Router();

router.post(
  '/chat',
  authGuard,
  roleGuard(ROLES.PATIENT),
  aiRateLimiter,
  validate(aiChatSchema),
  aiController.chat
);

router.get(
  '/history',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(aiHistorySchema),
  aiController.history
);

export default router;
