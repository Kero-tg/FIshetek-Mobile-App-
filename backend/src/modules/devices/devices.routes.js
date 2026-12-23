import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { devicesController } from './devices.controller.js';
import { createDeviceSchema, syncDeviceSchema } from './devices.validator.js';

const router = Router();

router.get('/', authGuard, roleGuard(ROLES.PATIENT), devicesController.list);
router.post('/', authGuard, roleGuard(ROLES.PATIENT), validate(createDeviceSchema), devicesController.create);
router.post('/:id/sync', authGuard, roleGuard(ROLES.PATIENT), validate(syncDeviceSchema), devicesController.sync);

export default router;
