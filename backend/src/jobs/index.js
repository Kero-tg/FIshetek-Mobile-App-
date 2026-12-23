import cron from 'node-cron';
import { env } from '../config/env.js';
import { runDailyScheduleSweep } from './dailyScheduleWorker.js';
import { runDailyStreakReset } from './dailyStreakWorker.js';
import { runMissedDoseSweep } from './missedDoseWorker.js';

let scheduledTasks = [];

/**
 * Registers background cron schedules when ENABLE_CRON_JOBS is true.
 */
export function startCronJobs() {
  if (!env.ENABLE_CRON_JOBS || env.NODE_ENV === 'test') {
    return [];
  }

  const missedTask = cron.schedule('*/15 * * * *', () => {
    runMissedDoseSweep().catch((err) => {
      console.error('missedDoseWorker error:', err.message);
    });
  });

  const scheduleTask = cron.schedule('5 * * * *', () => {
    runDailyScheduleSweep().catch((err) => {
      console.error('dailyScheduleWorker error:', err.message);
    });
  });

  const streakTask = cron.schedule('10 * * * *', () => {
    runDailyStreakReset().catch((err) => {
      console.error('dailyStreakWorker error:', err.message);
    });
  });

  scheduledTasks = [missedTask, scheduleTask, streakTask];
  return scheduledTasks;
}

export function stopCronJobs() {
  for (const task of scheduledTasks) {
    task.stop();
  }
  scheduledTasks = [];
}
