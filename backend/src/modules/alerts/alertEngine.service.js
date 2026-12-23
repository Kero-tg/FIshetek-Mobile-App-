import { resolvePlanThresholds } from '../../config/clinicalDefaults.js';
import { ALERT_SEVERITIES } from '../../constants/enums.js';
import { dispatcherService } from '../notifications/dispatcher.service.js';
import * as alertsRepo from './alerts.repository.js';

function evalGlucose(val, thresholds) {
  if (val < thresholds.glucose_critical_low) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: Very low glucose',
      detail: `Glucose ${val} mg/dL is below ${thresholds.glucose_critical_low} mg/dL.`,
    };
  }
  if (val > thresholds.glucose_high) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: High glucose',
      detail: `Glucose ${val} mg/dL exceeded ${thresholds.glucose_high} mg/dL.`,
    };
  }
  if (val < thresholds.glucose_low) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Low glucose',
      detail: `Glucose ${val} mg/dL is below target (${thresholds.glucose_low} mg/dL).`,
    };
  }
  if (val > thresholds.tir_high) {
    return { status: 'Above target', severity: null };
  }
  if (val >= 80 && val <= 130) {
    return { status: 'Optimal', severity: null };
  }
  return { status: 'In target', severity: null };
}

function evalBp(sys, dia, thresholds) {
  if (sys >= thresholds.bp_systolic_high || dia >= thresholds.bp_diastolic_high) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: Hypertensive crisis reading',
      detail: `Blood pressure ${sys}/${dia} mmHg reached critical limit.`,
    };
  }
  if (sys >= 140 || dia >= 90) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: High blood pressure',
      detail: `Blood pressure ${sys}/${dia} mmHg is elevated (>= 140/90).`,
    };
  }
  if (sys < thresholds.bp_systolic_low || dia < thresholds.bp_diastolic_low) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Low blood pressure',
      detail: `Blood pressure ${sys}/${dia} mmHg is below ${thresholds.bp_systolic_low}/${thresholds.bp_diastolic_low} mmHg.`,
      follow_up_prompt: 'low_bp_symptoms',
    };
  }
  return { status: 'In target', severity: null };
}

function evalWeight(val, conditionsSet, thresholds, weightBaselines) {
  if (!conditionsSet.has('HeartFailure') || !weightBaselines) {
    return { status: 'Stable', severity: null };
  }

  const gain24h = weightBaselines.min24h !== null ? val - weightBaselines.min24h : 0;
  const gain7d = weightBaselines.ref7d !== null ? val - weightBaselines.ref7d : 0;

  if (gain24h >= thresholds.hf_weight_gain_24h_kg) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Sudden 24h weight gain',
      detail: `Weight increased by ${gain24h.toFixed(1)} kg in 24 hours.`,
    };
  }
  if (gain7d >= thresholds.hf_weight_gain_7d_kg) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: 7-day weight gain',
      detail: `Weight increased by ${gain7d.toFixed(1)} kg over 7 days.`,
    };
  }
  return { status: 'Stable', severity: null };
}

function evalPef(val, pefPersonalBest, thresholds) {
  if (pefPersonalBest === null || pefPersonalBest === undefined) {
    return {
      status: 'Baseline needed',
      severity: null,
      needs_personal_best: true,
    };
  }
  const pct = (val / pefPersonalBest) * 100;
  if (pct < thresholds.pef_red_percent) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: Peak flow red zone',
      detail: `PEF ${val} L/min is ${Math.round(pct)}% of personal best (${pefPersonalBest} L/min).`,
    };
  }
  if (pct < thresholds.pef_yellow_percent) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Peak flow yellow zone',
      detail: `PEF ${val} L/min is ${Math.round(pct)}% of personal best (${pefPersonalBest} L/min).`,
    };
  }
  return { status: 'In target', severity: null };
}

function evalSpo2(val, conditionsSet, thresholds) {
  const hasCOPD = conditionsSet.has('COPD');
  if (val < thresholds.spo2_critical_low) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: Low oxygen saturation',
      detail: `SpO2 ${val}% is below critical threshold (${thresholds.spo2_critical_low}%).`,
    };
  }
  if (hasCOPD) {
    return { status: 'In target', severity: null };
  }
  if (val <= 94) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Low oxygen saturation',
      detail: `SpO2 ${val}% is below 95% normal range.`,
    };
  }
  return { status: 'Optimal', severity: null };
}

function evalSecondaryVital(type, val) {
  if (type === 'pulse') {
    if (val < 40 || val > 130) {
      return {
        status: 'Critical',
        severity: ALERT_SEVERITIES.CRITICAL,
        title: 'Critical: Abnormal heart rate',
        detail: `Pulse ${val} bpm is outside safe bounds.`,
      };
    }
    if (val < 50 || val > 110) {
      return {
        status: 'Warning',
        severity: ALERT_SEVERITIES.WARNING,
        title: 'Warning: Elevated/low heart rate',
        detail: `Pulse ${val} bpm is outside 50–110 bpm.`,
      };
    }
    return { status: 'In target', severity: null };
  }
  if (val < 8 || val > 30) {
    return {
      status: 'Critical',
      severity: ALERT_SEVERITIES.CRITICAL,
      title: 'Critical: Abnormal respiratory rate',
      detail: `Respiratory rate ${val}/min is outside safe bounds.`,
    };
  }
  if (val < 12 || val > 20) {
    return {
      status: 'Warning',
      severity: ALERT_SEVERITIES.WARNING,
      title: 'Warning: Respiratory rate outside normal range',
      detail: `Respiratory rate ${val}/min is outside 12–20/min.`,
    };
  }
  return { status: 'In target', severity: null };
}

/**
 * Pure clinical vital threshold evaluator (deterministic, unit-testable).
 */
export function evaluateVitalMeasurement({
  vital_type,
  value_primary,
  value_secondary,
  pef_personal_best,
  conditionsSet,
  thresholds,
  weightBaselines = null,
}) {
  const base = {
    status: 'In target',
    severity: null,
    title: null,
    detail: null,
    follow_up_prompt: null,
    needs_personal_best: false,
  };

  let outcome;
  switch (vital_type) {
    case 'glucose':
      outcome = evalGlucose(value_primary, thresholds);
      break;
    case 'bp':
      outcome = evalBp(value_primary, value_secondary, thresholds);
      break;
    case 'weight':
      outcome = evalWeight(value_primary, conditionsSet, thresholds, weightBaselines);
      break;
    case 'pef':
      outcome = evalPef(value_primary, pef_personal_best, thresholds);
      break;
    case 'spo2':
      outcome = evalSpo2(value_primary, conditionsSet, thresholds);
      break;
    default:
      outcome = evalSecondaryVital(vital_type, value_primary);
      break;
  }

  return { ...base, ...outcome };
}

export function createAlertEngineService({
  repo = alertsRepo,
  dispatcher = dispatcherService,
} = {}) {
  async function dispatchAlertNotifications({
    patientId,
    patientName,
    alert,
    thresholds,
    autoShare,
    client,
  }) {
    const isCritical = alert.severity === ALERT_SEVERITIES.CRITICAL;
    const category = isCritical ? 'critical_alert' : 'warning_alert';
    const detailWithPatient = patientName ? `${patientName}: ${alert.detail}` : alert.detail;
    const metadata = { alert_id: alert.id, patient_id: patientId, severity: alert.severity };

    await dispatcher.sendToUser({
      userId: patientId,
      targetRole: 'Patient',
      category,
      title: alert.title,
      detail: alert.detail,
      metadata,
      sendPush: true,
      client,
    });

    const allowCaregiver = isCritical
      ? Boolean(thresholds.notify_caregiver && autoShare)
      : Boolean(thresholds.notify_caregiver);

    await dispatcher.notifyLinkedCareTeam(patientId, {
      category,
      title: alert.title,
      detail: detailWithPatient,
      metadata,
      includeDoctors: true,
      includeCaregivers: allowCaregiver,
      sendPush: true,
      sendSmsToCaregivers: isCritical && allowCaregiver,
      client,
    });
  }

  return {
    evaluateVitalMeasurement,

    async resolveContext(patientId, client) {
      const ctx = await repo.getPatientClinicalContext(patientId, client);
      if (!ctx) return null;
      const conditionsSet = new Set(ctx.conditions);
      const thresholds = resolvePlanThresholds(ctx.plan, conditionsSet);
      return {
        profile: ctx.profile,
        conditionsSet,
        thresholds,
      };
    },

    async createAndRouteAlert({
      patientId,
      patientName,
      readingId = null,
      symptomLogId = null,
      checkinId = null,
      severity,
      title,
      detail,
      thresholds,
      autoShare,
      client,
    }) {
      const alert = await repo.insertAlert(
        {
          patient_id: patientId,
          reading_id: readingId,
          symptom_log_id: symptomLogId,
          checkin_id: checkinId,
          severity,
          title,
          detail,
        },
        client
      );

      await dispatchAlertNotifications({
        patientId,
        patientName,
        alert,
        thresholds,
        autoShare,
        client,
      });

      return alert;
    },

    async escalateReadingAlertToCritical({
      patientId,
      patientName,
      readingId,
      symptomLogId,
      extraDetail,
      fallbackTitle,
      fallbackDetail,
      thresholds,
      autoShare,
      client,
    }) {
      const existing = await repo.findLatestAlertByReadingId(readingId, patientId, client);
      let alert;
      if (existing) {
        alert = await repo.escalateAlertToCritical(
          existing.id,
          patientId,
          symptomLogId,
          extraDetail,
          client
        );
      } else {
        alert = await repo.insertAlert(
          {
            patient_id: patientId,
            reading_id: readingId,
            symptom_log_id: symptomLogId,
            severity: ALERT_SEVERITIES.CRITICAL,
            title: fallbackTitle,
            detail: fallbackDetail,
          },
          client
        );
      }

      await dispatchAlertNotifications({
        patientId,
        patientName,
        alert,
        thresholds,
        autoShare,
        client,
      });

      return alert;
    },
  };
}

export const alertEngineService = createAlertEngineService();
