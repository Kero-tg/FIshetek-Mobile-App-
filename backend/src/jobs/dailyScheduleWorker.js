import * as medsRepo from '../modules/medications/medications.repository.js';
import { generateScheduleForDay } from '../modules/medications/medications.service.js';
import { getLocalDateString } from '../utils/timezone.js';

/**
 * Ensures today's medication_logs exist in each patient's local timezone.
 * Uses ON CONFLICT DO NOTHING so repeated hourly sweeps are safe and idempotent.
 */
export async function runDailyScheduleSweep({ repo = medsRepo } = {}) {
  const meds = await repo.listActiveDailyMedicationsForScheduleGen();
  let createdCount = 0;

  for (const med of meds) {
    const localDate = getLocalDateString(new Date(), med.timezone);
    const inserted = await generateScheduleForDay(med, localDate, med.timezone, repo);
    createdCount += inserted.length;
  }
  return createdCount;
}
