import { z } from 'zod';
import { ALERT_SEVERITIES } from '../../constants/enums.js';

export const listAlertsSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
    severity: z
      .enum([ALERT_SEVERITIES.CRITICAL, ALERT_SEVERITIES.WARNING, ALERT_SEVERITIES.REMINDER])
      .optional(),
    page: z.coerce.number().int().min(1).optional(),
    limit: z.coerce.number().int().min(1).max(100).optional(),
  }),
};

export const dismissAlertSchema = {
  params: z.object({
    id: z.string().uuid(),
  }),
};
