import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { generateVoucherCode } from '../../utils/voucherCode.js';
import * as rewardsRepo from './rewards.repository.js';

export function createRewardsService({
  repo = rewardsRepo,
  runTransaction = withTransaction,
  voucherCodeFn = generateVoucherCode,
} = {}) {
  return {
    async getRewards(patientId) {
      const summary = await repo.getPatientRewardsSummary(patientId);
      if (!summary) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient profile not found');
      }
      return summary;
    },

    async redeemOffer(patientId, offerId) {
      return runTransaction(async (client) => {
        const profile = await repo.lockPatientProfileForUpdate(patientId, client);
        if (!profile) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient profile not found');
        }

        const offer = await repo.findActiveOfferById(offerId, client);
        if (!offer) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Reward offer not found');
        }

        if (profile.points < offer.points_cost) {
          throw new AppError(
            409,
            ERROR_CODES.INSUFFICIENT_POINTS,
            'Insufficient points to redeem this offer'
          );
        }

        const remaining_points = await repo.deductPatientPoints(
          patientId,
          offer.points_cost,
          client
        );

        const voucher_code = voucherCodeFn();
        await repo.insertRedemption(
          {
            patient_id: patientId,
            offer_id: offer.id,
            points_spent: offer.points_cost,
            voucher_code,
          },
          client
        );

        return { voucher_code, remaining_points };
      });
    },
  };
}

export const rewardsService = createRewardsService();
