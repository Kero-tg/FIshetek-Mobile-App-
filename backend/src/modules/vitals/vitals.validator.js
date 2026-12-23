import { z } from 'zod';
import { CLINICAL_VITAL_BOUNDS } from '../../config/clinicalDefaults.js';
import { VITAL_SOURCES, VITAL_TYPES } from '../../constants/enums.js';

function validateClinicalBounds(data, ctx) {
  const { vital_type, value_primary, value_secondary } = data;

  if (vital_type === 'bp') {
    const { min: sMin, max: sMax } = CLINICAL_VITAL_BOUNDS.bp_systolic;
    const { min: dMin, max: dMax } = CLINICAL_VITAL_BOUNDS.bp_diastolic;
    if (value_primary < sMin || value_primary > sMax) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['value_primary'],
        message: `Systolic BP must be between ${sMin} and ${sMax} mmHg`,
      });
    }
    if (value_secondary === null || value_secondary === undefined) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['value_secondary'],
        message: 'Diastolic BP (value_secondary) is required for blood pressure readings',
      });
      return;
    }
    if (value_secondary < dMin || value_secondary > dMax) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['value_secondary'],
        message: `Diastolic BP must be between ${dMin} and ${dMax} mmHg`,
      });
    }
    if (value_primary <= value_secondary) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['value_primary'],
        message: 'Systolic BP must be greater than diastolic BP',
      });
    }
    return;
  }

  const bounds = CLINICAL_VITAL_BOUNDS[vital_type];
  if (bounds && (value_primary < bounds.min || value_primary > bounds.max)) {
    ctx.addIssue({
      code: z.ZodIssueCode.custom,
      path: ['value_primary'],
      message: `${vital_type} must be between ${bounds.min} and ${bounds.max}`,
    });
  }
}

export const vitalReadingBodySchema = z
  .object({
    vital_type: z.enum(VITAL_TYPES),
    value_primary: z.number(),
    value_secondary: z.number().nullable().optional(),
    tag: z.string().trim().max(64).nullable().optional(),
    note: z.string().trim().max(1000).nullable().optional(),
    source: z.enum(VITAL_SOURCES).default('manual'),
    recorded_at: z.string().datetime().optional(),
  })
  .superRefine(validateClinicalBounds);

export const createVitalSchema = {
  body: vitalReadingBodySchema,
};

export const listVitalsSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
    type: z.enum(VITAL_TYPES).optional(),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};
