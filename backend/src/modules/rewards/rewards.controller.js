import { asyncHandler } from '../../utils/asyncHandler.js';
import { rewardsService } from './rewards.service.js';

export function createRewardsController(service = rewardsService) {
  return {
    getRewards: asyncHandler(async (req, res) => {
      const result = await service.getRewards(req.user.id);
      res.status(200).json(result);
    }),

    redeem: asyncHandler(async (req, res) => {
      const result = await service.redeemOffer(req.user.id, req.validated.body.offer_id);
      res.status(200).json(result);
    }),
  };
}

export const rewardsController = createRewardsController();
