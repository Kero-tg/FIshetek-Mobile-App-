import { resolvePlanThresholds } from '../../config/clinicalDefaults.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import { getLocalDateString } from '../../utils/timezone.js';
import * as medsRepo from '../medications/medications.repository.js';
import { generateScheduleForDay } from '../medications/medications.service.js';
import { dispatcherService } from '../notifications/dispatcher.service.js';
import * as doctorRepo from './doctor.repository.js';

function formatPlanResponse(patientId, planRow, conditionsSet) {
  const thresholds = resolvePlanThresholds(planRow, conditionsSet);
  return {
    patient_id: patientId,
    doctor_id: planRow?.doctor_id ?? null,
    doctor_name: planRow?.doctor_name ?? null,
    thresholds: {
      glucose_high: thresholds.glucose_high,
      glucose_critical_low: thresholds.glucose_critical_low,
      glucose_low: thresholds.glucose_low,
      tir_high: thresholds.tir_high,
      bp_systolic_high: thresholds.bp_systolic_high,
      bp_diastolic_high: thresholds.bp_diastolic_high,
      bp_systolic_low: thresholds.bp_systolic_low,
      bp_diastolic_low: thresholds.bp_diastolic_low,
      spo2_critical_low: thresholds.spo2_critical_low,
      pef_yellow_percent: thresholds.pef_yellow_percent,
      pef_red_percent: thresholds.pef_red_percent,
      hf_weight_gain_24h_kg: thresholds.hf_weight_gain_24h_kg,
      hf_weight_gain_7d_kg: thresholds.hf_weight_gain_7d_kg,
    },
    checkin_required: thresholds.checkin_required,
    notify_caregiver: thresholds.notify_caregiver,
    fluid_limit_liters: thresholds.fluid_limit_liters,
    plan_notes: planRow?.plan_notes ?? null,
    follow_up_tasks: planRow?.follow_up_tasks ?? [],
    updated_at: planRow?.updated_at ?? null,
  };
}

export function createDoctorService({
  repo = doctorRepo,
  medsRepository = medsRepo,
  dispatcher = dispatcherService,
  runTransaction = withTransaction,
} = {}) {
  async function notifyPatientAndCaregivers({
    patientId,
    category,
    title,
    detail,
    metadata,
    client,
  }) {
    await dispatcher.sendToUser({
      userId: patientId,
      targetRole: 'Patient',
      category,
      title,
      detail,
      metadata,
      sendPush: true,
      client,
    });

    await dispatcher.notifyLinkedCareTeam(patientId, {
      category,
      title,
      detail,
      metadata,
      includeDoctors: false,
      includeCaregivers: true,
      sendPush: true,
      sendSmsToCaregivers: false,
      client,
    });
  }

  return {
    async listPatients(doctorId, query) {
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listDoctorPatients(doctorId, {
        search: query.search || '',
        limit,
        offset,
      });
      return formatPaginated(rows, total, page, limit);
    },

    async getPlan(patientId) {
      const info = await repo.getPatientConditionsAndTimezone(patientId);
      if (!info) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
      }
      const planRow = await repo.getFollowUpPlanWithDoctor(patientId);
      return formatPlanResponse(patientId, planRow, new Set(info.conditions));
    },

    async updatePlan(doctor, patientId, payload) {
      const { formatted, changeLogId } = await runTransaction(async (client) => {
        const info = await repo.getPatientConditionsAndTimezone(patientId, client);
        if (!info) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
        }
        const beforePlan = await repo.getFollowUpPlanWithDoctor(patientId, client);
        const afterPlan = await repo.upsertFollowUpPlan(patientId, doctor.id, payload, client);

        const log = await repo.insertPlanChangeLog(
          {
            patient_id: patientId,
            doctor_id: doctor.id,
            entity: 'plan',
            entity_id: patientId,
            changes_json: { before: beforePlan, after: afterPlan },
          },
          client
        );

        const formattedPlan = formatPlanResponse(
          patientId,
          { ...afterPlan, doctor_name: doctor.full_name },
          new Set(info.conditions)
        );

        return { formatted: formattedPlan, changeLogId: log.id };
      });

      const doctorTitle = doctor.full_name.startsWith('Dr.') ? doctor.full_name : `Dr. ${doctor.full_name}`;
      await notifyPatientAndCaregivers({
        patientId,
        category: 'plan_updated',
        title: 'Follow-up plan updated',
        detail: `${doctorTitle} updated the follow-up plan.`,
        metadata: { patient_id: patientId, change_log_id: changeLogId },
      });

      return { plan: formatted, change_log_id: changeLogId };
    },

    async addPatientMedication(doctor, patientId, payload) {
      const { medication, changeLogId } = await runTransaction(async (client) => {
        const info = await repo.getPatientConditionsAndTimezone(patientId, client);
        if (!info) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
        }

        const med = await medsRepository.insertMedication(
          {
            patient_id: patientId,
            ...payload,
            last_modified_by: doctor.id,
            last_modified_at: new Date(),
          },
          client
        );

        const localDate = getLocalDateString(new Date(), info.patient.timezone);
        await generateScheduleForDay(med, localDate, info.patient.timezone, medsRepository, client);

        const log = await repo.insertPlanChangeLog(
          {
            patient_id: patientId,
            doctor_id: doctor.id,
            entity: 'medication',
            entity_id: med.id,
            changes_json: { before: null, after: med },
          },
          client
        );

        return { medication: med, changeLogId: log.id };
      });

      const doctorTitle = doctor.full_name.startsWith('Dr.') ? doctor.full_name : `Dr. ${doctor.full_name}`;
      await notifyPatientAndCaregivers({
        patientId,
        category: 'medication_updated',
        title: 'Medication added',
        detail: `${doctorTitle} added ${medication.name} (${medication.dose}).`,
        metadata: { patient_id: patientId, medication_id: medication.id, change_log_id: changeLogId },
      });

      return { medication, change_log_id: changeLogId };
    },

    async updatePatientMedication(doctor, patientId, medId, payload) {
      const { medication, changeLogId } = await runTransaction(async (client) => {
        const info = await repo.getPatientConditionsAndTimezone(patientId, client);
        if (!info) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
        }

        const beforeMed = await medsRepository.findMedicationByIdForPatient(medId, patientId, client);
        if (!beforeMed) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Medication not found for this patient');
        }

        const afterMed = await medsRepository.updateMedicationByDoctor(
          medId,
          patientId,
          payload,
          doctor.id,
          client
        );

        // Regenerate ONLY future scheduled doses; historical taken/missed logs are preserved
        await medsRepository.deleteFutureScheduledLogs(medId, client);
        if (afterMed.is_active) {
          const localDate = getLocalDateString(new Date(), info.patient.timezone);
          const times = Array.isArray(afterMed.times_json) ? afterMed.times_json : [];
          if (afterMed.repeat_rule !== 'as_needed' && times.length > 0) {
            await generateScheduleForDay(
              afterMed,
              localDate,
              info.patient.timezone,
              medsRepository,
              client,
              { futureOnly: true }
            );
          }
        }

        const log = await repo.insertPlanChangeLog(
          {
            patient_id: patientId,
            doctor_id: doctor.id,
            entity: 'medication',
            entity_id: medId,
            changes_json: { before: beforeMed, after: afterMed },
          },
          client
        );

        return { medication: afterMed, changeLogId: log.id };
      });

      const doctorTitle = doctor.full_name.startsWith('Dr.') ? doctor.full_name : `Dr. ${doctor.full_name}`;
      await notifyPatientAndCaregivers({
        patientId,
        category: 'medication_updated',
        title: 'Medication updated',
        detail: `${doctorTitle} updated ${medication.name} (${medication.dose}).`,
        metadata: { patient_id: patientId, medication_id: medication.id, change_log_id: changeLogId },
      });

      return { medication, change_log_id: changeLogId };
    },
  };
}

export const doctorService = createDoctorService();
