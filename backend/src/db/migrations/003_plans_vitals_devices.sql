CREATE TABLE follow_up_plans (
  patient_id UUID PRIMARY KEY REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  doctor_id UUID REFERENCES doctor_profiles(user_id) ON DELETE SET NULL,
  glucose_high INTEGER CHECK (glucose_high IS NULL OR glucose_high BETWEEN 100 AND 600),
  glucose_critical_low INTEGER CHECK (glucose_critical_low IS NULL OR glucose_critical_low BETWEEN 20 AND 100),
  glucose_low INTEGER CHECK (glucose_low IS NULL OR glucose_low BETWEEN 40 AND 140),
  tir_high INTEGER CHECK (tir_high IS NULL OR tir_high BETWEEN 100 AND 300),
  bp_systolic_high INTEGER CHECK (bp_systolic_high IS NULL OR bp_systolic_high BETWEEN 110 AND 260),
  bp_diastolic_high INTEGER CHECK (bp_diastolic_high IS NULL OR bp_diastolic_high BETWEEN 70 AND 160),
  bp_systolic_low INTEGER CHECK (bp_systolic_low IS NULL OR bp_systolic_low BETWEEN 60 AND 120),
  bp_diastolic_low INTEGER CHECK (bp_diastolic_low IS NULL OR bp_diastolic_low BETWEEN 35 AND 80),
  spo2_critical_low INTEGER CHECK (spo2_critical_low IS NULL OR spo2_critical_low BETWEEN 70 AND 96),
  pef_yellow_percent INTEGER CHECK (pef_yellow_percent IS NULL OR pef_yellow_percent BETWEEN 50 AND 95),
  pef_red_percent INTEGER CHECK (pef_red_percent IS NULL OR pef_red_percent BETWEEN 20 AND 75),
  hf_weight_gain_24h_kg DOUBLE PRECISION CHECK (hf_weight_gain_24h_kg IS NULL OR hf_weight_gain_24h_kg BETWEEN 0.2 AND 10),
  hf_weight_gain_7d_kg DOUBLE PRECISION CHECK (hf_weight_gain_7d_kg IS NULL OR hf_weight_gain_7d_kg BETWEEN 0.5 AND 15),
  fluid_limit_liters DOUBLE PRECISION CHECK (fluid_limit_liters IS NULL OR fluid_limit_liters BETWEEN 0.5 AND 6),
  checkin_required BOOLEAN NOT NULL DEFAULT TRUE,
  notify_caregiver BOOLEAN NOT NULL DEFAULT TRUE,
  plan_notes TEXT,
  follow_up_tasks JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE plan_change_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  doctor_id UUID NOT NULL REFERENCES doctor_profiles(user_id) ON DELETE RESTRICT,
  entity plan_change_entity NOT NULL,
  entity_id UUID NOT NULL,
  changes_json JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE connected_devices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  name VARCHAR(120) NOT NULL,
  device_type VARCHAR(80) NOT NULL,
  connected BOOLEAN NOT NULL DEFAULT TRUE,
  last_synced_at TIMESTAMPTZ
);

CREATE TABLE vital_readings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  device_id UUID REFERENCES connected_devices(id) ON DELETE SET NULL,
  vital_type vital_type NOT NULL,
  value_primary DOUBLE PRECISION NOT NULL,
  value_secondary DOUBLE PRECISION,
  tag VARCHAR(64),
  note TEXT,
  source vital_source NOT NULL DEFAULT 'manual',
  status VARCHAR(64) NOT NULL,
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
