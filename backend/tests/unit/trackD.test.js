import { describe, expect, it, vi } from 'vitest';
import { runDailyStreakReset } from '../../src/jobs/dailyStreakWorker.js';
import { createAiService } from '../../src/modules/ai/ai.service.js';
import { createDoctorService } from '../../src/modules/doctor/doctor.service.js';
import { computeReportMetrics, createReportsService } from '../../src/modules/reports/reports.service.js';
import {
  computeNextStreak,
  createGamificationService,
} from '../../src/modules/rewards/gamification.service.js';
import { createRewardsService } from '../../src/modules/rewards/rewards.service.js';

const fakeTx = async (work) => work({ fake: true });

describe('Track D — Gamification, Rewards FOR UPDATE, Doctor Audit, Reports & AI', () => {
  it('computes timezone-aware daily streaks and resets expired streaks', async () => {
    expect(computeNextStreak(0, null, '2026-12-20')).toBe(1);
    expect(computeNextStreak(4, '2026-12-20', '2026-12-20')).toBe(4);
    expect(computeNextStreak(4, '2026-12-19', '2026-12-20')).toBe(5);
    expect(computeNextStreak(4, '2026-12-17', '2026-12-20')).toBe(1);

    const awardBadges = vi.fn(async () => {});
    const gam = createGamificationService({
      repo: {
        lockPatientProfileForUpdate: async () => ({
          user_id: 'p-1',
          points: 100,
          streak_days: 6,
          last_streak_date: new Date(Date.now() - 24 * 60 * 60 * 1000),
        }),
        updatePointsAndStreak: async (_id, data) => ({
          points: 110,
          streak_days: data.streakDays,
        }),
        getBadgeEvaluationMetrics: async () => ({
          unearnedBadges: [{ id: 'b-7', code: 'STREAK_7' }],
          recentGlucose: [],
          checkinsCount: 0,
          weeklyActivityMin: 0,
        }),
        awardBadges,
      },
    });
    const res = await gam.awardActivity('p-1', 10, 'Africa/Cairo');
    expect(res.total_points).toBe(110);
    expect(awardBadges).toHaveBeenCalled();

    const resetIds = [];
    await runDailyStreakReset({
      repo: {
        listActiveStreakPatients: async () => [
          { user_id: 'p-old', streak_days: 3, last_streak_date: '2020-01-01', timezone: 'Africa/Cairo' },
        ],
        resetPatientStreaks: async (ids) => {
          resetIds.push(...ids);
          return ids.length;
        },
      },
    });
    expect(resetIds).toEqual(['p-old']);
  });

  it('prevents over-redemption under concurrent reward requests using FOR UPDATE lock', async () => {
    let pointsBalance = 500;
    const lockChain = Promise.resolve();
    let activeLock = lockChain;

    const rewardsService = createRewardsService({
      runTransaction: async (work) => {
        const next = activeLock.then(() => work({ locked: true }));
        activeLock = next.catch(() => {});
        return next;
      },
      voucherCodeFn: () => `FSK-${Math.random().toString(16).slice(2, 6)}`,
      repo: {
        lockPatientProfileForUpdate: async () => ({ user_id: 'p-1', points: pointsBalance }),
        findActiveOfferById: async () => ({ id: 'off-1', points_cost: 500 }),
        deductPatientPoints: async (_pid, cost) => {
          pointsBalance -= cost;
          return pointsBalance;
        },
        insertRedemption: async (d) => d,
      },
    });

    const results = await Promise.allSettled([
      rewardsService.redeemOffer('p-1', 'off-1'),
      rewardsService.redeemOffer('p-1', 'off-1'),
    ]);

    const fulfilled = results.filter((r) => r.status === 'fulfilled');
    const rejected = results.filter((r) => r.status === 'rejected');
    expect(fulfilled).toHaveLength(1);
    expect(fulfilled[0].value.remaining_points).toBe(0);
    expect(rejected).toHaveLength(1);
    expect(rejected[0].reason.code).toBe('INSUFFICIENT_POINTS');
  });

  it('writes plan_change_log and notifies Patient + Caregiver on Doctor plan & med edits', async () => {
    const insertPlanChangeLog = vi.fn(async () => ({ id: 'cl-1' }));
    const sendToUser = vi.fn(async () => {});
    const notifyLinkedCareTeam = vi.fn(async () => {});
    const deleteFutureScheduledLogs = vi.fn(async () => {});

    const doctorService = createDoctorService({
      runTransaction: fakeTx,
      dispatcher: { sendToUser, notifyLinkedCareTeam },
      repo: {
        getPatientConditionsAndTimezone: async () => ({
          patient: { id: 'p-1', timezone: 'Africa/Cairo' },
          conditions: ['Diabetes'],
        }),
        getFollowUpPlanWithDoctor: async () => ({ glucose_high: 250 }),
        upsertFollowUpPlan: async () => ({
          patient_id: 'p-1',
          doctor_id: 'doc-1',
          glucose_high: 230,
          updated_at: '2026-12-20T10:00:00Z',
        }),
        insertPlanChangeLog,
      },
      medsRepository: {
        findMedicationByIdForPatient: async () => ({
          id: 'med-1',
          patient_id: 'p-1',
          name: 'Metformin',
          dose: '500 mg',
        }),
        updateMedicationByDoctor: async () => ({
          id: 'med-1',
          patient_id: 'p-1',
          name: 'Metformin',
          dose: '1000 mg',
          repeat_rule: 'daily',
          times_json: ['08:00', '20:00'],
          is_active: true,
        }),
        deleteFutureScheduledLogs,
        insertScheduledLogsBulk: async () => [],
      },
    });

    await doctorService.updatePlan(
      { id: 'doc-1', full_name: 'Dr. Sara Mahmoud' },
      'p-1',
      { thresholds: { glucose_high: 230 } }
    );
    expect(insertPlanChangeLog).toHaveBeenCalledWith(
      expect.objectContaining({ entity: 'plan' }),
      expect.anything()
    );
    expect(sendToUser).toHaveBeenCalledWith(
      expect.objectContaining({ userId: 'p-1', category: 'plan_updated' })
    );
    expect(notifyLinkedCareTeam).toHaveBeenCalledWith(
      'p-1',
      expect.objectContaining({ category: 'plan_updated', includeCaregivers: true })
    );

    await doctorService.updatePatientMedication(
      { id: 'doc-1', full_name: 'Sara Mahmoud' },
      'p-1',
      'med-1',
      { dose: '1000 mg' }
    );
    expect(deleteFutureScheduledLogs).toHaveBeenCalledWith('med-1', expect.anything());
    expect(insertPlanChangeLog).toHaveBeenCalledWith(
      expect.objectContaining({ entity: 'medication' }),
      expect.anything()
    );
    expect(sendToUser).toHaveBeenCalledWith(
      expect.objectContaining({ userId: 'p-1', category: 'medication_updated' })
    );
  });

  it('computes TIR%, average, highest, lowest and blocks unconsented export download', async () => {
    const metrics = computeReportMetrics(
      [
        { vital_type: 'glucose', value_primary: 50, recorded_at: '2026-12-19T08:00:00Z' },
        { vital_type: 'glucose', value_primary: 100, recorded_at: '2026-12-19T12:00:00Z' },
        { vital_type: 'glucose', value_primary: 150, recorded_at: '2026-12-19T18:00:00Z' },
        { vital_type: 'glucose', value_primary: 220, recorded_at: '2026-12-19T22:00:00Z' },
      ],
      { glucose_low: 70, tir_high: 180, glucose_critical_low: 54 }
    );
    expect(metrics.average).toBe(130);
    expect(metrics.highest).toBe(220);
    expect(metrics.lowest).toBe(50);
    expect(metrics.tir_percent).toBe(50);
    expect(metrics.time_below_70_percent).toBe(25);
    expect(metrics.time_below_54_percent).toBe(25);

    const bpMetrics = computeReportMetrics(
      [{ vital_type: 'bp', value_primary: 120, recorded_at: '2026-12-19T08:00:00Z' }],
      { glucose_low: 70, tir_high: 180, glucose_critical_low: 54 },
      'bp'
    );
    expect(bpMetrics.average).toBe(120);
    expect(bpMetrics.tir_percent).toBeNull();

    const reportsService = createReportsService({
      repo: {
        findValidExportByToken: async () => ({
          token: 'tok-1234567890123456',
          patient_id: 'p-1',
          file_path: '/tmp/x.pdf',
        }),
      },
      linksRepository: {
        findActiveLink: async () => ({ permissions_json: { reports_and_ai: 'Ask first' } }),
      },
    });

    await expect(
      reportsService.verifyAndGetExportFile({ id: 'cg-1', role: 'Caregiver' }, 'tok-1234567890123456')
    ).rejects.toMatchObject({ statusCode: 403, code: 'CONSENT_DENIED' });
  });

  it('persists AI messages and always returns non-diagnostic disclaimer', async () => {
    const inserted = [];
    const aiService = createAiService({
      repo: {
        getPatientAiContext: async () => ({
          profile: { language: 'en', diabetes_type: 'Type 2' },
          conditions: ['Diabetes'],
          vitalsSummary: [{ vital_type: 'glucose', count: 3, avg_val: 112, min_val: 98, max_val: 126 }],
          recentAlerts: [],
          recentSymptoms: [],
          recentHistory: [],
        }),
        insertAiMessage: async (m) => inserted.push(m),
      },
      medsRepository: { calculateAdherencePercent: async () => 95 },
      llmFn: async () => 'Your 3 readings averaged 112 mg/dL with 95% adherence.',
    });

    const res = await aiService.chat({ id: 'p-1', language: 'en' }, 'Summarize my week');
    expect(res.reply).toContain('112 mg/dL');
    expect(res.disclaimer).toMatch(/not medical advice/i);
    expect(inserted).toHaveLength(2);
    expect(inserted[0].sender).toBe('user');
    expect(inserted[1].sender).toBe('assistant');
  });
});
