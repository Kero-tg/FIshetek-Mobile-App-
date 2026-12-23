/**
 * Default medical alert thresholds (Section 4.1) and lifestyle reference targets (Section 6.2).
 * Used whenever a patient's follow_up_plans row is absent or has NULL threshold columns.
 */
export const DEFAULT_THRESHOLDS = Object.freeze({
  glucose_critical_low: 54,
  glucose_low: 70,
  tir_high: 180,
  glucose_high: 250,
  bp_systolic_high: 180,
  bp_diastolic_high: 120,
  bp_systolic_low: 90,
  bp_diastolic_low: 60,
  spo2_critical_low_copd: 88,
  spo2_critical_low_default: 90,
  pef_yellow_percent: 80,
  pef_red_percent: 50,
  hf_weight_gain_24h_kg: 1.0,
  hf_weight_gain_7d_kg: 2.3,
  checkin_required: true,
  notify_caregiver: true,
});

export const LIFESTYLE_DEFAULTS = Object.freeze({
  sleep_target_hours: 7.0,
  sleep_range_label: '7–9 hours',
  hydration_liters_female: 2.2,
  hydration_liters_male: 3.0,
  hydration_liters_unspecified: 2.6,
});

export const CLINICAL_VITAL_BOUNDS = Object.freeze({
  glucose: { min: 20, max: 800 },
  bp_systolic: { min: 40, max: 300 },
  bp_diastolic: { min: 25, max: 200 },
  weight: { min: 10, max: 400 },
  spo2: { min: 40, max: 100 },
  pef: { min: 50, max: 900 },
  pulse: { min: 25, max: 250 },
  resp_rate: { min: 4, max: 60 },
});

/**
 * Resolves effective thresholds for a patient by falling back to medical defaults for NULL fields.
 * @param {object|null|undefined} plan
 * @param {Set<string>} conditionsSet
 */
export function resolvePlanThresholds(plan, conditionsSet = new Set()) {
  const hasCOPD = conditionsSet.has('COPD');
  const defaultSpo2 = hasCOPD
    ? DEFAULT_THRESHOLDS.spo2_critical_low_copd
    : DEFAULT_THRESHOLDS.spo2_critical_low_default;

  return {
    glucose_critical_low: plan?.glucose_critical_low ?? DEFAULT_THRESHOLDS.glucose_critical_low,
    glucose_low: plan?.glucose_low ?? DEFAULT_THRESHOLDS.glucose_low,
    tir_high: plan?.tir_high ?? DEFAULT_THRESHOLDS.tir_high,
    glucose_high: plan?.glucose_high ?? DEFAULT_THRESHOLDS.glucose_high,
    bp_systolic_high: plan?.bp_systolic_high ?? DEFAULT_THRESHOLDS.bp_systolic_high,
    bp_diastolic_high: plan?.bp_diastolic_high ?? DEFAULT_THRESHOLDS.bp_diastolic_high,
    bp_systolic_low: plan?.bp_systolic_low ?? DEFAULT_THRESHOLDS.bp_systolic_low,
    bp_diastolic_low: plan?.bp_diastolic_low ?? DEFAULT_THRESHOLDS.bp_diastolic_low,
    spo2_critical_low: plan?.spo2_critical_low ?? defaultSpo2,
    pef_yellow_percent: plan?.pef_yellow_percent ?? DEFAULT_THRESHOLDS.pef_yellow_percent,
    pef_red_percent: plan?.pef_red_percent ?? DEFAULT_THRESHOLDS.pef_red_percent,
    hf_weight_gain_24h_kg: plan?.hf_weight_gain_24h_kg ?? DEFAULT_THRESHOLDS.hf_weight_gain_24h_kg,
    hf_weight_gain_7d_kg: plan?.hf_weight_gain_7d_kg ?? DEFAULT_THRESHOLDS.hf_weight_gain_7d_kg,
    fluid_limit_liters: plan?.fluid_limit_liters ?? null,
    checkin_required: plan?.checkin_required ?? DEFAULT_THRESHOLDS.checkin_required,
    notify_caregiver: plan?.notify_caregiver ?? DEFAULT_THRESHOLDS.notify_caregiver,
  };
}

/**
 * Computes daily hydration target in liters, honoring Doctor fluid restriction override first.
 * @param {object|null|undefined} plan
 * @param {string|null|undefined} gender
 */
export function resolveHydrationTarget(plan, gender) {
  if (plan?.fluid_limit_liters !== null && plan?.fluid_limit_liters !== undefined) {
    return {
      hydration_target_liters: Number(plan.fluid_limit_liters),
      is_fluid_restricted: true,
    };
  }
  const normalized = (gender || '').trim().toLowerCase();
  let target = LIFESTYLE_DEFAULTS.hydration_liters_unspecified;
  if (normalized === 'female') target = LIFESTYLE_DEFAULTS.hydration_liters_female;
  if (normalized === 'male') target = LIFESTYLE_DEFAULTS.hydration_liters_male;

  return {
    hydration_target_liters: target,
    is_fluid_restricted: false,
  };
}
