import { z } from 'zod';
import { VITAL_TYPES } from '../../constants/enums.js';

export const getReportsSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  query: z.object({
    range: z.enum(['daily', 'weekly', 'monthly', 'quarterly']).default('weekly'),
    vital_type: z.enum(VITAL_TYPES).default('glucose'),
  }),
};

export const exportReportSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z.object({
    range: z.enum(['daily', 'weekly', 'monthly', 'quarterly']).default('weekly'),
    format: z.enum(['pdf', 'json']).default('pdf'),
  }),
};

export const downloadExportSchema = {
  params: z.object({
    token: z.string().trim().min(16).max(64),
  }),
};
