CREATE TABLE medications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  name VARCHAR(120) NOT NULL,
  dose VARCHAR(64) NOT NULL,
  form VARCHAR(40) NOT NULL,
  repeat_rule VARCHAR(64) NOT NULL,
  times_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  reminder_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  last_modified_by UUID REFERENCES users(id) ON DELETE SET NULL,
  last_modified_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE medication_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  medication_id UUID NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  scheduled_at TIMESTAMPTZ NOT NULL,
  status med_log_status NOT NULL DEFAULT 'scheduled',
  taken_at TIMESTAMPTZ,
  UNIQUE (medication_id, scheduled_at)
);

CREATE TABLE checkin_questions (
  question_id VARCHAR(64) PRIMARY KEY,
  applies_to JSONB NOT NULL,
  options_json JSONB NOT NULL,
  red_flag_answer VARCHAR(32) NOT NULL,
  text_en TEXT NOT NULL,
  text_ar TEXT NOT NULL,
  display_order INTEGER NOT NULL
);

CREATE TABLE daily_checkins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  feeling checkin_feeling NOT NULL,
  answers_json JSONB NOT NULL,
  note TEXT,
  checkin_date DATE NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (patient_id, checkin_date)
);

CREATE TABLE symptom_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  reading_id UUID REFERENCES vital_readings(id) ON DELETE SET NULL,
  symptoms_json JSONB NOT NULL,
  severity symptom_severity NOT NULL,
  note TEXT,
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE meal_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  meal_type VARCHAR(40) NOT NULL,
  items TEXT NOT NULL,
  carbs VARCHAR(32),
  hydration_liters DOUBLE PRECISION CHECK (hydration_liters IS NULL OR (hydration_liters >= 0 AND hydration_liters <= 15)),
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE activity_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  activity_name VARCHAR(120) NOT NULL,
  duration_min INTEGER NOT NULL DEFAULT 0 CHECK (duration_min >= 0 AND duration_min <= 1440),
  intensity activity_intensity NOT NULL DEFAULT 'Moderate',
  sleep_hours DOUBLE PRECISION CHECK (sleep_hours IS NULL OR (sleep_hours >= 0 AND sleep_hours <= 24)),
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
