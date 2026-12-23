import { describe, expect, it, vi } from 'vitest';
import { createAlertEngineService } from '../../src/modules/alerts/alertEngine.service.js';
import { createAlertsService } from '../../src/modules/alerts/alerts.service.js';
import { createDevicesService } from '../../src/modules/devices/devices.service.js';
import { createDispatcherService } from '../../src/modules/notifications/dispatcher.service.js';
import { createVitalsService } from '../../src/modules/vitals/vitals.service.js';
import { createVitalSchema } from '../../src/modules/vitals/vitals.validator.js';

const fakeTx = async (work) => work({ fake: true });

describe('Track B — Vitals, Devices Deduplication, Alerts & Dispatcher', () => {
  it('validates clinical bounds on POST /vitals body (422 cases)', () => {
    expect(
      createVitalSchema.body.safeParse({ vital_type: 'glucose', value_primary: 15 }).success
    ).toBe(false);
    expect(
      createVitalSchema.body.safeParse({ vital_type: 'bp', value_primary: 120 }).success
    ).toBe(false);
    expect(
      createVitalSchema.body.safeParse({
        vital_type: 'bp',
        value_primary: 80,
        value_secondary: 90,
      }).success
    ).toBe(false);
    expect(
      createVitalSchema.body.safeParse({
        vital_type: 'bp',
        value_primary: 120,
        value_secondary: 80,
      }).success
    ).toBe(true);
  });

  it('routes Critical alerts with SMS to Caregiver only when notify_caregiver and autoShare are enabled', async () => {
    const sendSmsFn = vi.fn(async () => {});
    const sendPushFn = vi.fn(async () => {});
    const insertNotification = vi.fn(async (n) => ({ id: 'n1', ...n }));

    const dispatcher = createDispatcherService({
      repo: {
        insertNotification,
        findPushTokensForUser: async () => [{ fcm_token: 'tok-1', platform: 'android' }],
      },
      linksRepository: {
        listActiveLinkedUsersByRole: async (_pid, role) =>
          role === 'Caregiver'
            ? [{ user_id: 'cg-1', phone: '+201001112223' }]
            : [{ user_id: 'doc-1', phone: null }],
      },
      sendPushFn,
      sendSmsFn,
    });

    const engine = createAlertEngineService({
      repo: {
        insertAlert: async (a) => ({ id: 'alert-1', ...a }),
      },
      dispatcher,
    });

    await engine.createAndRouteAlert({
      patientId: 'p-1',
      patientName: 'Ahmed',
      readingId: 'r-1',
      severity: 'Critical',
      title: 'Critical: High glucose',
      detail: '320 mg/dL',
      thresholds: { notify_caregiver: true },
      autoShare: true,
    });

    expect(sendSmsFn).toHaveBeenCalledTimes(1);
    expect(sendSmsFn).toHaveBeenCalledWith(
      expect.objectContaining({ to: '+201001112223' })
    );
    expect(insertNotification).toHaveBeenCalledTimes(3); // patient + doctor + caregiver
  });

  it('skips duplicate BLE device readings without firing duplicate alerts or awarding points', async () => {
    const seenKeys = new Set();
    const createAndRouteAlert = vi.fn(async (a) => ({ id: 'al-1', ...a }));

    const devicesService = createDevicesService({
      runTransaction: fakeTx,
      awardPointsFn: async (_id, pts) => ({ points_earned: pts }),
      repo: {
        findDeviceByIdForPatient: async () => ({ id: 'dev-1', patient_id: 'p-1' }),
        insertSyncedReadingIfNew: async (r) => {
          const key = `${r.device_id}:${r.recorded_at.toISOString()}`;
          if (seenKeys.has(key)) return null;
          seenKeys.add(key);
          return { id: `r-${seenKeys.size}`, ...r };
        },
        touchDeviceLastSynced: vi.fn(async () => {}),
      },
      vitalsRepository: {
        getWeightBaselines: async () => null,
        updateLatestPatientWeight: vi.fn(async () => {}),
      },
      alertEngine: {
        resolveContext: async () => ({
          profile: { full_name: 'Ahmed', pef_personal_best: null, emergency_alerts_auto_share: true },
          conditionsSet: new Set(['Diabetes']),
          thresholds: { glucose_critical_low: 54, glucose_low: 70, tir_high: 180, glucose_high: 250 },
        }),
        createAndRouteAlert,
      },
    });

    const batch = [{ vital_type: 'glucose', value_primary: 310, recorded_at: '2026-12-20T08:00:00Z' }];
    const first = await devicesService.syncDevice({ id: 'p-1', timezone: 'Africa/Cairo' }, 'dev-1', batch);
    expect(first.synced_count).toBe(1);
    expect(first.skipped_duplicates).toBe(0);
    expect(first.alerts_triggered).toHaveLength(1);
    expect(first.points_earned).toBe(10);

    const second = await devicesService.syncDevice({ id: 'p-1', timezone: 'Africa/Cairo' }, 'dev-1', batch);
    expect(second.synced_count).toBe(0);
    expect(second.skipped_duplicates).toBe(1);
    expect(second.alerts_triggered).toHaveLength(0);
    expect(second.points_earned).toBe(0);
    expect(createAndRouteAlert).toHaveBeenCalledTimes(1);
  });

  it('enforces ConsentGuard categories on GET /vitals for linked users when type omitted', async () => {
    const vitalsService = createVitalsService({
      repo: {
        listVitals: async ({ allowGlucose, allowOtherVitals }) => ({
          rows: [{ allowGlucose, allowOtherVitals }],
          total: 1,
        }),
      },
    });

    await expect(
      vitalsService.listVitals(
        { id: 'doc-1', role: 'Doctor' },
        { patient_id: 'p-1' },
        { permissions_json: { glucose_readings: 'Ask first', bp_and_weight: 'Not shared' } }
      )
    ).rejects.toMatchObject({ statusCode: 403, code: 'CONSENT_DENIED' });

    const onlyGlucose = await vitalsService.listVitals(
      { id: 'doc-1', role: 'Doctor' },
      { patient_id: 'p-1' },
      { permissions_json: { glucose_readings: 'Allowed', bp_and_weight: 'Ask first' } }
    );
    expect(onlyGlucose.data[0]).toEqual({ allowGlucose: true, allowOtherVitals: false });
  });

  it('acknowledges alert on dismiss without deleting it', async () => {
    const alertsStore = [
      { id: 'a-1', patient_id: 'p-1', severity: 'Critical', patient_acknowledged_at: null },
    ];
    const alertsService = createAlertsService({
      repo: {
        dismissAlertByPatient: async (id, pid) => {
          const item = alertsStore.find((a) => a.id === id && a.patient_id === pid);
          if (!item) return null;
          item.patient_acknowledged_at = '2026-12-20T09:00:00Z';
          return item;
        },
        listAlertsForLinkedUser: async () => ({ rows: alertsStore, total: alertsStore.length }),
      },
    });

    const dismissed = await alertsService.dismissAlert('p-1', 'a-1');
    expect(dismissed.acknowledged_at).toBe('2026-12-20T09:00:00Z');
    const doctorList = await alertsService.listAlerts({ id: 'doc-1', role: 'Doctor' }, {});
    expect(doctorList.data).toHaveLength(1);
    expect(doctorList.data[0].patient_acknowledged_at).toBe('2026-12-20T09:00:00Z');
  });
});
