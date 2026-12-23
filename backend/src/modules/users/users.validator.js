import { z } from 'zod';
import { ROLES } from '../../constants/enums.js';

export const setRoleSchema = {
  body: z.object({
    role: z.enum([ROLES.PATIENT, ROLES.CAREGIVER, ROLES.DOCTOR]),
  }),
};

export const updatePreferencesSchema = {
  body: z
    .object({
      language: z.enum(['en', 'ar']).optional(),
      timezone: z
        .string()
        .trim()
        .min(1)
        .max(64)
        .refine((tz) => {
          try {
            Intl.DateTimeFormat('en-US', { timeZone: tz });
            return true;
          } catch {
            return false;
          }
        }, 'Invalid IANA timezone')
        .optional(),
    })
    .refine((d) => d.language !== undefined || d.timezone !== undefined, {
      message: 'At least one of language or timezone is required',
    }),
};

export const registerPushTokenSchema = {
  body: z.object({
    fcm_token: z.string().trim().min(10).max(4096),
    platform: z.enum(['android', 'ios', 'web']),
  }),
};

export const deletePushTokenSchema = {
  body: z.object({
    fcm_token: z.string().trim().min(10).max(4096),
  }),
};
