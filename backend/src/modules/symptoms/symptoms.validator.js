import { z } from 'zod';
import { SYMPTOM_SEVERITIES } from '../../constants/enums.js';

export const createSymptomSchema = {
  body: z.object({
    symptoms: z.array(z.string().trim().min(1).max(80)).min(1).max(20),
    severity: z.enum(SYMPTOM_SEVERITIES),
    note: z.string().trim().max(1000).nullable().optional(),
    reading_id: z.string().uuid().nullable().optional(),
  }),
};

export const listSymptomsSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};
