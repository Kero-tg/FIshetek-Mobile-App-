import { describe, expect, it } from 'vitest';
import { resolvePlanThresholds } from '../../src/config/clinicalDefaults.js';
import { evaluateVitalMeasurement } from '../../src/modules/alerts/alertEngine.service.js';

describe('Clinical Alert Engine (Section 4.1 boundary verification)', () => {
  it('evaluates glucose ranges accurately including TIR, Above target (no alert), Warning, Critical', () => {
    const thresholds = resolvePlanThresholds(null, new Set(['Diabetes']));
    const evalG = (val) =>
      evaluateVitalMeasurement({
        vital_type: 'glucose',
        value_primary: val,
        conditionsSet: new Set(['Diabetes']),
        thresholds,
      });

    expect(evalG(53)).toMatchObject({ status: 'Critical', severity: 'Critical' });
    expect(evalG(54)).toMatchObject({ status: 'Warning', severity: 'Warning' });
    expect(evalG(69)).toMatchObject({ status: 'Warning', severity: 'Warning' });
    expect(evalG(70)).toMatchObject({ status: 'In target', severity: null });
    expect(evalG(105)).toMatchObject({ status: 'Optimal', severity: null });
    expect(evalG(180)).toMatchObject({ status: 'In target', severity: null });
    expect(evalG(181)).toMatchObject({ status: 'Above target', severity: null });
    expect(evalG(250)).toMatchObject({ status: 'Above target', severity: null });
    expect(evalG(251)).toMatchObject({ status: 'Critical', severity: 'Critical' });
  });

  it('evaluates high BP (Warning/Critical) and low BP (Warning + follow_up_prompt)', () => {
    const thresholds = resolvePlanThresholds(null, new Set(['Hypertension']));
    const evalBp = (sys, dia) =>
      evaluateVitalMeasurement({
        vital_type: 'bp',
        value_primary: sys,
        value_secondary: dia,
        conditionsSet: new Set(['Hypertension']),
        thresholds,
      });

    expect(evalBp(122, 78)).toMatchObject({ status: 'In target', severity: null });
    expect(evalBp(140, 85)).toMatchObject({ status: 'Warning', severity: 'Warning', follow_up_prompt: null });
    expect(evalBp(180, 100)).toMatchObject({ status: 'Critical', severity: 'Critical' });
    expect(evalBp(135, 120)).toMatchObject({ status: 'Critical', severity: 'Critical' });
    expect(evalBp(88, 65)).toMatchObject({
      status: 'Warning',
      severity: 'Warning',
      follow_up_prompt: 'low_bp_symptoms',
    });
    expect(evalBp(100, 58)).toMatchObject({
      status: 'Warning',
      severity: 'Warning',
      follow_up_prompt: 'low_bp_symptoms',
    });
  });

  it('guards Asthma PEF when pef_personal_best is null and detects Yellow/Red zones when set', () => {
    const thresholds = resolvePlanThresholds(null, new Set(['Asthma']));
    const noBase = evaluateVitalMeasurement({
      vital_type: 'pef',
      value_primary: 200,
      pef_personal_best: null,
      conditionsSet: new Set(['Asthma']),
      thresholds,
    });
    expect(noBase).toMatchObject({
      status: 'Baseline needed',
      severity: null,
      needs_personal_best: true,
    });

    const yellow = evaluateVitalMeasurement({
      vital_type: 'pef',
      value_primary: 350,
      pef_personal_best: 500,
      conditionsSet: new Set(['Asthma']),
      thresholds,
    });
    expect(yellow).toMatchObject({ status: 'Warning', severity: 'Warning' });

    const red = evaluateVitalMeasurement({
      vital_type: 'pef',
      value_primary: 240,
      pef_personal_best: 500,
      conditionsSet: new Set(['Asthma']),
      thresholds,
    });
    expect(red).toMatchObject({ status: 'Critical', severity: 'Critical' });
  });

  it('applies COPD (88-92% accepted, <88% Critical) vs non-COPD (90-94% Warning, <90% Critical) SpO2 rules', () => {
    const copdSet = new Set(['COPD']);
    const copdThresh = resolvePlanThresholds(null, copdSet);
    expect(
      evaluateVitalMeasurement({ vital_type: 'spo2', value_primary: 89, conditionsSet: copdSet, thresholds: copdThresh })
    ).toMatchObject({ status: 'In target', severity: null });
    expect(
      evaluateVitalMeasurement({ vital_type: 'spo2', value_primary: 87, conditionsSet: copdSet, thresholds: copdThresh })
    ).toMatchObject({ status: 'Critical', severity: 'Critical' });

    const otherSet = new Set(['Asthma']);
    const otherThresh = resolvePlanThresholds(null, otherSet);
    expect(
      evaluateVitalMeasurement({ vital_type: 'spo2', value_primary: 92, conditionsSet: otherSet, thresholds: otherThresh })
    ).toMatchObject({ status: 'Warning', severity: 'Warning' });
    expect(
      evaluateVitalMeasurement({ vital_type: 'spo2', value_primary: 89, conditionsSet: otherSet, thresholds: otherThresh })
    ).toMatchObject({ status: 'Critical', severity: 'Critical' });
  });

  it('triggers Warning (never Critical alone) for Heart Failure 24h >=1.0kg or 7d >=2.3kg weight gain', () => {
    const hfSet = new Set(['HeartFailure']);
    const thresh = resolvePlanThresholds(null, hfSet);
    expect(
      evaluateVitalMeasurement({
        vital_type: 'weight',
        value_primary: 81.1,
        conditionsSet: hfSet,
        thresholds: thresh,
        weightBaselines: { min24h: 80.0, ref7d: 80.5 },
      })
    ).toMatchObject({ status: 'Warning', severity: 'Warning' });

    expect(
      evaluateVitalMeasurement({
        vital_type: 'weight',
        value_primary: 82.4,
        conditionsSet: hfSet,
        thresholds: thresh,
        weightBaselines: { min24h: 82.0, ref7d: 80.0 },
      })
    ).toMatchObject({ status: 'Warning', severity: 'Warning' });
  });
});
