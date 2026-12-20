import { z } from 'zod';
import { ACTIVITY_INTENSITIES } from '../../constants/enums.js';

export const createMealSchema = {
  body: z.object({
    meal_type: z.enum(['Breakfast', 'Lunch', 'Dinner', 'Snack', 'Hydration']),
    items: z.string().trim().min(1).max(500),
    carbs: z.string().trim().max(32).nullable().optional(),
    hydration_liters: z.number().min(0).max(15).nullable().optional(),
  }),
};

export const createActivitySchema = {
  body: z.object({
    activity_name: z.string().trim().min(1).max(120),
    duration_min: z.number().int().min(0).max(1440).default(0),
    intensity: z.enum(ACTIVITY_INTENSITIES).default('Moderate'),
    sleep_hours: z.number().min(0).max(24).nullable().optional(),
  }),
};

export const getLifestyleSchema = {
  query: z.object({
    patient_id: z.string().uuid().optional(),
  }),
};
