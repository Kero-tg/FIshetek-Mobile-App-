import { z } from 'zod';

const timeHHmmRegex = /^([01]\d|2[0-3]):[0-5]\d$/;

export const createMedicationSchema = {
  body: z
    .object({
      name: z.string().trim().min(1).max(120),
      dose: z.string().trim().min(1).max(64),
      form: z.enum(['pill', 'inhaler', 'injection', 'liquid', 'other']).default('pill'),
      repeat_rule: z.enum(['daily', 'twice_daily', 'weekly', 'as_needed']).default('daily'),
      times_json: z.array(z.string().regex(timeHHmmRegex, 'Time must be HH:mm 24h format')).default([]),
      reminder_enabled: z.boolean().default(true),
    })
    .superRefine((d, ctx) => {
      if (d.repeat_rule !== 'as_needed' && d.times_json.length === 0) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['times_json'],
          message: 'At least one scheduled time is required for scheduled medications',
        });
      }
    }),
};

export const listMedicationsSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
  }),
};

export const logDoseSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z.object({
    scheduled_at: z.string().datetime().optional(),
    status: z.literal('taken').default('taken'),
  }),
};

export const deleteMedicationSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
};
