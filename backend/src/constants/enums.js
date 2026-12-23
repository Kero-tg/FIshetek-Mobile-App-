export const ROLES = Object.freeze({
  PATIENT: 'Patient',
  CAREGIVER: 'Caregiver',
  DOCTOR: 'Doctor',
});

export const CONDITIONS = Object.freeze([
  'Diabetes',
  'Hypertension',
  'Asthma',
  'HeartFailure',
  'COPD',
]);

export const PERMISSION_KEYS = Object.freeze([
  'glucose_readings',
  'bp_and_weight',
  'medication_data',
  'symptoms_and_meals',
  'reports_and_ai',
]);

export const PERMISSION_VALUES = Object.freeze({
  ALLOWED: 'Allowed',
  ASK_FIRST: 'Ask first',
  NOT_SHARED: 'Not shared',
});

export const DEFAULT_PERMISSIONS = Object.freeze({
  glucose_readings: PERMISSION_VALUES.ALLOWED,
  bp_and_weight: PERMISSION_VALUES.ALLOWED,
  medication_data: PERMISSION_VALUES.ALLOWED,
  symptoms_and_meals: PERMISSION_VALUES.ALLOWED,
  reports_and_ai: PERMISSION_VALUES.ASK_FIRST,
});

export const VITAL_TYPES = Object.freeze([
  'glucose',
  'bp',
  'weight',
  'spo2',
  'pef',
  'pulse',
  'resp_rate',
]);

export const VITAL_SOURCES = Object.freeze(['manual', 'voice', 'device_sync']);

export const ALERT_SEVERITIES = Object.freeze({
  CRITICAL: 'Critical',
  WARNING: 'Warning',
  REMINDER: 'Reminder',
});

export const CHECKIN_FEELINGS = Object.freeze(['Good', 'Okay', 'Not well']);
export const SYMPTOM_SEVERITIES = Object.freeze(['Mild', 'Moderate', 'Severe']);
export const ACTIVITY_INTENSITIES = Object.freeze(['Low', 'Moderate', 'High']);
