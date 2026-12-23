import { z } from 'zod';
import { CONDITIONS } from '../../constants/enums.js';

export const patientProfileSchema = {
  body: z.object({
    full_name: z.string().trim().min(2).max(150),
    dob: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'dob must be YYYY-MM-DD'),
    gender: z.enum(['Male', 'Female', 'Unspecified']).nullable().optional(),
    height_cm: z.number().min(40).max(260),
    weight_kg: z.number().min(10).max(400),
    emergency_contact: z.string().trim().max(32).nullable().optional(),
    pef_personal_best: z.number().int().min(50).max(900).nullable().optional(),
  }),
};

export const patientConditionsSchema = {
  body: z.object({
    conditions: z.array(z.enum(CONDITIONS)).min(1).max(CONDITIONS.length),
    diabetes_type: z.enum(['Type 1', 'Type 2']).nullable().optional(),
  }),
};

export const caregiverProfileSchema = {
  body: z.object({
    full_name: z.string().trim().min(2).max(150),
    phone: z.string().trim().min(6).max(32),
    relationship: z.string().trim().min(2).max(64),
  }),
};

export const doctorProfileSchema = {
  body: z.object({
    full_name: z.string().trim().min(2).max(150),
    phone: z.string().trim().min(6).max(32),
    specialty_clinic: z.string().trim().min(2).max(150),
    license_number: z
      .string({ required_error: 'license_number is required' })
      .trim()
      .min(2, 'license_number is required')
      .max(80),
  }),
};
