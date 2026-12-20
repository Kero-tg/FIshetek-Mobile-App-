import { z } from 'zod';
import { CHECKIN_FEELINGS } from '../../constants/enums.js';

export const createCheckinSchema = {
  body: z.object({
    feeling: z.enum(CHECKIN_FEELINGS),
    answers: z
      .array(
        z.object({
          question_id: z.string().trim().min(1).max(64),
          answer: z.string().trim().min(1).max(32),
        })
      )
      .min(1),
    note: z.string().trim().max(1000).nullable().optional(),
  }),
};

export const listCheckinsSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};
