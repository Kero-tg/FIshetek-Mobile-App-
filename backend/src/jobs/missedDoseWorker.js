import { env } from '../config/env.js';
import { resolvePlanThresholds } from '../config/clinicalDefaults.js';
import { ALERT_SEVERITIES } from '../constants/enums.js';
import * as alertsRepo from '../modules/alerts/alerts.repository.js';
import * as medsRepo from '../modules/medications/medications.repository.js';
import { dispatcherService } from '../modules/notifications/dispatcher.service.js';

/**
 * Transitions overdue scheduled medication logs past graceMinutes to 'missed'
 * and notifies Patient, Doctor, and Caregiver (respecting notify_caregiver).
 * Idempotent via atomic UPDATE ... WHERE status = 'scheduled'.
 */
export async function runMissedDoseSweep({
  medRepo = medsRepo,
  alertRepo = alertsRepo,
  dispatcher = dispatcherService,
  graceMinutes = env.MISSED_DOSE_GRACE_MINUTES,
} = {}) {
  const missedRows = await medRepo.markOverdueDosesMissed(graceMinutes);
  for (const row of missedRows) {
    const ctx = await alertRepo.getPatientClinicalContext(row.patient_id);
    const thresholds = resolvePlanThresholds(ctx?.plan, new Set(ctx?.conditions || []));
    const patientName = ctx?.profile?.full_name || 'Patient';
    const title = 'Missed medication';
    const detail = `Missed medication: ${row.med_name} (${row.dose})`;

    const alert = await alertRepo.insertAlert({
      patient_id: row.patient_id,
      severity: ALERT_SEVERITIES.REMINDER,
      title,
      detail,
    });

    await dispatcher.sendToUser({
      userId: row.patient_id,
      targetRole: 'Patient',
      category: 'missed_medication',
      title: `Reminder: ${row.med_name}`,
      detail: `You missed your scheduled ${row.med_name} (${row.dose}) dose.`,
      metadata: { alert_id: alert.id, medication_id: row.medication_id },
      sendPush: true,
    });

    await dispatcher.notifyLinkedCareTeam(row.patient_id, {
      category: 'missed_medication',
      title,
      detail: `${patientName}: ${detail}`,
      metadata: { alert_id: alert.id, patient_id: row.patient_id },
      includeDoctors: true,
      includeCaregivers: Boolean(thresholds.notify_caregiver),
      sendPush: true,
      sendSmsToCaregivers: false,
    });
  }
  return missedRows.length;
}
