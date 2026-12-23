import { z } from 'zod';

export const redeemOfferSchema = {
  body: z.object({
    offer_id: z.string().uuid(),
  }),
};
