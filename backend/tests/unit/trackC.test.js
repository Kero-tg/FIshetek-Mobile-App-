import { describe, expect, it, vi } from 'vitest';
import { CHECKIN_QUESTIONS_BANK } from '../../src/constants/checkinQuestions.js';
import { runMissedDoseSweep } from '../../src/jobs/missedDoseWorker.js';
import { createCheckinsService } from '../../src/modules/checkins/checkins.service.js';
import { createLifestyleService } from '../../src/modules/lifestyle/lifestyle.service.js';
import { createMedicationsService } from '../../src/modules/medications/medications.service.js';
import { createSymptomsService } from '../../src/modules/symptoms/symptoms.service.js';

const fakeTx = async (work) => work({ fake: true });

describe('Track C — Medications, Missed-Dose Cron, Check-ins, Symptoms & Lifestyle', () => {
  it('logs medication dose idempotently without double-awarding points', async () => {
    const logState = { id: 'log-1', status: 'scheduled', taken_at: null };
    const medsService = createMedicationsService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      repo: {
        findMedicationByIdForPatient: async () => ({ id: 'med-1', patient_id: 'p-1' }),
        findDoseLogForUpdate: async () => ({ ...logState }),
        markDoseLogTakenIfNotTaken: async () => {
          if (logState.status === 'taken') return null;
          logState.status = 'taken';
          logState.taken_at = '2026-12-20T08:00:00Z';
          return { ...logState };
        },
        findDoseLogById: async () => ({ ...logState }),
        calculateAdherencePercent: async () => 100,
      },
    });

    const first = await medsService.logDose({ id: 'p-1', timezone: 'Africa/Cairo' }, 'med-1', {});
    expect(first.points_earned).toBe(10);
    expect(first.log.status).toBe('taken');

    const second = await medsService.logDose({ id: 'p-1', timezone: 'Africa/Cairo' }, 'med-1', {});
    expect(second.points_earned).toBe(0);
  });

  it('runs missed-dose cron atomically and idempotently without duplicate alerts', async () => {
    let alreadyMarked = false;
    const insertAlert = vi.fn(async (a) => ({ id: 'al-1', ...a }));
    const sendToUser = vi.fn(async () => {});
    const notifyLinkedCareTeam = vi.fn(async () => {});

    const runSweep = () =>
      runMissedDoseSweep({
        medRepo: {
          markOverdueDosesMissed: async () => {
            if (alreadyMarked) return [];
            alreadyMarked = true;
            return [
              {
                id: 'log-9',
                medication_id: 'med-1',
                patient_id: 'p-1',
                med_name: 'Metformin',
                dose: '500 mg',
              },
            ];
          },
        },
        alertRepo: {
          getPatientClinicalContext: async () => ({
            profile: { full_name: 'Ahmed' },
            conditions: ['Diabetes'],
            plan: { notify_caregiver: true },
          }),
          insertAlert,
        },
        dispatcher: { sendToUser, notifyLinkedCareTeam },
      });

    expect(await runSweep()).toBe(1);
    expect(await runSweep()).toBe(0); // second immediate run finds nothing due
    expect(insertAlert).toHaveBeenCalledTimes(1);
    expect(sendToUser).toHaveBeenCalledTimes(1);
    expect(notifyLinkedCareTeam).toHaveBeenCalledTimes(1);
  });

  it('deduplicates shared check-in questions and raises Critical on "Not well" + Red Flag', async () => {
    const createAndRouteAlert = vi.fn(async (a) => ({ id: 'al-c', ...a }));
    let savedToday = false;

    const checkinsService = createCheckinsService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      alertEngine: {
        resolveContext: async () => ({
          profile: { full_name: 'Ahmed', emergency_alerts_auto_share: true },
          thresholds: { notify_caregiver: true },
        }),
        createAndRouteAlert,
      },
      repo: {
        getPatientConditions: async () => ['Hypertension', 'HeartFailure', 'COPD'],
        getQuestionsForConditions: async (conds, lang) => {
          const tags = new Set(['ALL', ...conds]);
          return CHECKIN_QUESTIONS_BANK.filter((q) =>
            q.applies_to.some((t) => tags.has(t))
          ).map((q) => ({
            ...q,
            options: q.options_json,
            text: lang === 'ar' ? q.text_ar : q.text_en,
          }));
        },
        insertDailyCheckin: async (d) => {
          if (savedToday) {
            const err = new Error('dup');
            err.code = '23505';
            throw err;
          }
          savedToday = true;
          return { id: 'chk-1', ...d };
        },
        getRedFlagDefinitions: async () => CHECKIN_QUESTIONS_BANK,
      },
    });

    const qRes = await checkinsService.getQuestions({ id: 'p-1', language: 'ar' });
    const ids = qRes.data.map((q) => q.question_id);
    // breath_worse & meds_taken appear once despite overlapping 3 conditions
    expect(new Set(ids).size).toBe(ids.length);
    expect(ids.filter((x) => x === 'breath_worse')).toHaveLength(1);
    expect(qRes.data[0].text).toContain('أدويتك');

    const submitRes = await checkinsService.submitCheckin(
      { id: 'p-1', timezone: 'Africa/Cairo' },
      {
        feeling: 'Not well',
        answers: [{ question_id: 'breath_worse', answer: 'yes' }],
      }
    );
    expect(submitRes.alert_triggered.severity).toBe('Critical');
    expect(submitRes.points_earned).toBe(15);

    await expect(
      checkinsService.submitCheckin(
        { id: 'p-1', timezone: 'Africa/Cairo' },
        { feeling: 'Good', answers: [{ question_id: 'meds_taken', answer: 'yes' }] }
      )
    ).rejects.toMatchObject({ statusCode: 409, code: 'DUPLICATE_CHECKIN' });
  });

  it('escalates low-BP reading to Critical when dizziness/fainting symptom links reading_id', async () => {
    const escalateReadingAlertToCritical = vi.fn(async (a) => ({
      id: 'al-esc',
      severity: 'Critical',
      title: 'Critical: Low blood pressure',
      ...a,
    }));

    const symptomsService = createSymptomsService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      repo: {
        insertSymptomLog: async (s) => ({ id: 'sym-1', ...s }),
      },
      vitalsRepository: {
        findVitalReadingByIdForPatient: async () => ({
          id: 'r-lowbp',
          vital_type: 'bp',
          value_primary: 82,
          value_secondary: 54,
        }),
      },
      alertEngine: {
        resolveContext: async () => ({
          profile: { full_name: 'Ahmed', emergency_alerts_auto_share: true },
          conditionsSet: new Set(['Hypertension']),
          thresholds: { bp_systolic_low: 90, bp_diastolic_low: 60, notify_caregiver: true },
        }),
        escalateReadingAlertToCritical,
      },
    });

    const res = await symptomsService.logSymptoms(
      { id: 'p-1', timezone: 'Africa/Cairo' },
      { symptoms: ['Dizziness', 'Fainting'], severity: 'Moderate', reading_id: 'r-lowbp' }
    );
    expect(escalateReadingAlertToCritical).toHaveBeenCalledTimes(1);
    expect(res.alert_triggered.severity).toBe('Critical');
    expect(res.points_earned).toBe(5);
  });

  it('prevents double-tap points farming on scheduled meds and rejects unknown check-in question_id (422)', async () => {
    const insertAdHocTakenLog = vi.fn();
    const medsService = createMedicationsService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      repo: {
        findMedicationByIdForPatient: async () => ({
          id: 'med-1',
          patient_id: 'p-1',
          repeat_rule: 'daily',
        }),
        findDoseLogForUpdate: async () => null,
        findTodayLatestDoseLog: async () => ({ id: 'log-1', status: 'taken' }),
        insertAdHocTakenLog,
        calculateAdherencePercent: async () => 100,
      },
    });

    const doubleTap = await medsService.logDose({ id: 'p-1', timezone: 'Africa/Cairo' }, 'med-1', {});
    expect(doubleTap.points_earned).toBe(0);
    expect(insertAdHocTakenLog).not.toHaveBeenCalled();

    const checkinsService = createCheckinsService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      repo: {
        getRedFlagDefinitions: async () => [],
      },
    });

    await expect(
      checkinsService.submitCheckin(
        { id: 'p-1', timezone: 'Africa/Cairo' },
        { feeling: 'Good', answers: [{ question_id: 'fake_question', answer: 'yes' }] }
      )
    ).rejects.toMatchObject({ statusCode: 422, code: 'VALIDATION_ERROR' });
  });

  it('computes lifestyle hydration target with Doctor fluid_limit_liters override', async () => {
    const lifestyleService = createLifestyleService({
      repo: {
        getLifestyleSummary: async () => ({
          meals: [],
          activities: [],
          today_hydration_liters: 1.2,
          latest_sleep_hours: 7.5,
          gender: 'Female',
          fluid_limit_liters: 1.5,
        }),
      },
    });

    const summary = await lifestyleService.getSummary(
      { id: 'p-1', role: 'Patient', timezone: 'Africa/Cairo' },
      {}
    );
    expect(summary.targets).toEqual({
      sleep_target_hours: 7,
      sleep_range: '7–9 hours',
      hydration_target_liters: 1.5,
      is_fluid_restricted: true,
    });
  });
});
