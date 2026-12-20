import { z } from 'zod';
import { CLINICAL_VITAL_BOUNDS } from '../../config/clinicalDefaults.js';
import { VITAL_TYPES } from '../../constants/enums.js';

const syncedReadingItemSchema = z
  .object({
    vital_type: z.enum(VITAL_TYPES),
    value_primary: z.number(),
    value_secondary: z.number().nullable().optional(),
    tag: z.string().trim().max(64).nullable().optional(),
    recorded_at: z.string().datetime(),
  })
  .superRefine((data, ctx) => {
    if (data.vital_type === 'bp') {
      const s = CLINICAL_VITAL_BOUNDS.bp_systolic;
      const d = CLINICAL_VITAL_BOUNDS.bp_diastolic;
      if (data.value_primary < s.min || data.value_primary > s.max) {
        ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['value_primary'], message: 'Invalid systolic BP' });
      }
      if (data.value_secondary === null || data.value_secondary === undefined) {
        ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['value_secondary'], message: 'Diastolic BP required' });
        return;
      }
      if (data.value_secondary < d.min || data.value_secondary > d.max || data.value_primary <= data.value_secondary) {
        ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['value_secondary'], message: 'Invalid diastolic BP' });
      }
      return;
    }
    const b = CLINICAL_VITAL_BOUNDS[data.vital_type];
    if (b && (data.value_primary < b.min || data.value_primary > b.max)) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, path: ['value_primary'], message: `Out of bounds for ${data.vital_type}` });
    }
  });

export const createDeviceSchema = {
  body: z.object({
    name: z.string().trim().min(2).max(120),
    device_type: z.string().trim().min(2).max(80),
  }),
};

export const syncDeviceSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z.object({
    readings: z.array(syncedReadingItemSchema).min(1).max(200),
  }),
};
