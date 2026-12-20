import { z } from 'zod';

export const aiChatSchema = {
  body: z.object({
    message: z.string().trim().min(1).max(2000),
  }),
};

export const aiHistorySchema = {
  query: z.object({
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};
