import { z } from 'zod';

const timeHHmmRegex = /^([01]\d|2[0-3]):[0-5]\d$/;

export const listDoctorPatientsSchema = {
  query: z.object({
    search: z.string().trim().max(100).optional(),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};

export const patientIdParamSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
};

const thresholdsSchema = z.object({
  glucose_high: z.number().int().min(100).max(600).nullable().optional(),
  glucose_critical_low: z.number().int().min(20).max(100).nullable().optional(),
  glucose_low: z.number().int().min(40).max(140).nullable().optional(),
  tir_high: z.number().int().min(100).max(300).nullable().optional(),
  bp_systolic_high: z.number().int().min(110).max(260).nullable().optional(),
  bp_diastolic_high: z.number().int().min(70).max(160).nullable().optional(),
  bp_systolic_low: z.number().int().min(60).max(120).nullable().optional(),
  bp_diastolic_low: z.number().int().min(35).max(80).nullable().optional(),
  spo2_critical_low: z.number().int().min(70).max(96).nullable().optional(),
  pef_yellow_percent: z.number().int().min(50).max(95).nullable().optional(),
  pef_red_percent: z.number().int().min(20).max(75).nullable().optional(),
  hf_weight_gain_24h_kg: z.number().min(0.2).max(10).nullable().optional(),
  hf_weight_gain_7d_kg: z.number().min(0.5).max(15).nullable().optional(),
});

export const updatePlanSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z.object({
    thresholds: thresholdsSchema.optional(),
    checkin_required: z.boolean().optional(),
    notify_caregiver: z.boolean().optional(),
    fluid_limit_liters: z.number().min(0.5).max(6).nullable().optional(),
    plan_notes: z.string().trim().max(2000).nullable().optional(),
    follow_up_tasks: z.array(z.string().trim().min(1).max(300)).max(30).optional(),
  }),
};

export const doctorCreateMedSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z
    .object({
      name: z.string().trim().min(1).max(120),
      dose: z.string().trim().min(1).max(64),
      form: z.enum(['pill', 'inhaler', 'injection', 'liquid', 'other']).default('pill'),
      repeat_rule: z.enum(['daily', 'twice_daily', 'weekly', 'as_needed']).default('daily'),
      times_json: z.array(z.string().regex(timeHHmmRegex, 'Time must be HH:mm')).default([]),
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

export const doctorUpdateMedSchema = {
  params: z.object({
    id: z.string().uuid(),
    medId: z.string().uuid(),
  }),
  body: z
    .object({
      name: z.string().trim().min(1).max(120).optional(),
      dose: z.string().trim().min(1).max(64).optional(),
      form: z.enum(['pill', 'inhaler', 'injection', 'liquid', 'other']).optional(),
      repeat_rule: z.enum(['daily', 'twice_daily', 'weekly', 'as_needed']).optional(),
      times_json: z.array(z.string().regex(timeHHmmRegex, 'Time must be HH:mm')).optional(),
      reminder_enabled: z.boolean().optional(),
      is_active: z.boolean().optional(),
    })
    .refine((d) => Object.keys(d).length > 0, {
      message: 'At least one medication field must be provided',
    }),
};
