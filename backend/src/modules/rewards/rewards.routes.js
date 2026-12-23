import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { rewardsController } from './rewards.controller.js';
import { redeemOfferSchema } from './rewards.validator.js';

const router = Router();

router.get('/', authGuard, roleGuard(ROLES.PATIENT), rewardsController.getRewards);
router.post('/redeem', authGuard, roleGuard(ROLES.PATIENT), validate(redeemOfferSchema), rewardsController.redeem);

export default router;
