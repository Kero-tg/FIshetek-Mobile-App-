import { z } from 'zod';
import { PERMISSION_VALUES } from '../../constants/enums.js';

const permValueEnum = z.enum([
  PERMISSION_VALUES.ALLOWED,
  PERMISSION_VALUES.ASK_FIRST,
  PERMISSION_VALUES.NOT_SHARED,
]);

export const requestLinkSchema = {
  body: z.object({
    code: z.string().trim().regex(/^\d{6}$/, 'Share code must be 6 digits'),
  }),
};

export const respondLinkSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
  body: z.object({
    approve: z.boolean(),
  }),
};

export const listLinksPaginationSchema = {
  query: z.object({
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};

export const patchPermissionsSchema = {
  body: z
    .object({
      link_id: z.string().uuid().optional(),
      emergency_alerts_auto_share: z.boolean().optional(),
      permissions: z
        .object({
          glucose_readings: permValueEnum.optional(),
          bp_and_weight: permValueEnum.optional(),
          medication_data: permValueEnum.optional(),
          symptoms_and_meals: permValueEnum.optional(),
          reports_and_ai: permValueEnum.optional(),
        })
        .optional(),
    })
    .refine(
      (b) => b.emergency_alerts_auto_share !== undefined || (b.permissions && Object.keys(b.permissions).length > 0),
      { message: 'Provide emergency_alerts_auto_share or at least one permission field' }
    ),
};

export const revokeLinkSchema = {
  params: z.object({
    linkId: z.string().uuid(),
  }),
};
