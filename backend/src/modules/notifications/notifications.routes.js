import { Router } from 'express';
import { authGuard } from '../../middleware/authGuard.js';
import { validate } from '../../middleware/validate.js';
import { notificationsController } from './notifications.controller.js';
import { listNotificationsSchema } from './notifications.validator.js';

const router = Router();

router.get('/', authGuard, validate(listNotificationsSchema), notificationsController.list);
router.post('/read-all', authGuard, notificationsController.readAll);

export default router;
