CREATE TABLE patient_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  dob DATE NOT NULL,
  gender VARCHAR(20) CHECK (gender IS NULL OR gender IN ('Male', 'Female', 'Unspecified')),
  height_cm DOUBLE PRECISION NOT NULL CHECK (height_cm BETWEEN 40 AND 260),
  weight_kg DOUBLE PRECISION NOT NULL CHECK (weight_kg BETWEEN 10 AND 400),
  emergency_contact VARCHAR(32),
  share_code CHAR(6) NOT NULL UNIQUE,
  diabetes_type VARCHAR(32) CHECK (diabetes_type IS NULL OR diabetes_type IN ('Type 1', 'Type 2')),
  pef_personal_best INTEGER CHECK (pef_personal_best IS NULL OR pef_personal_best BETWEEN 50 AND 900),
  points INTEGER NOT NULL DEFAULT 0 CHECK (points >= 0),
  streak_days INTEGER NOT NULL DEFAULT 0 CHECK (streak_days >= 0),
  last_streak_date DATE,
  emergency_alerts_auto_share BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE patient_conditions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  condition_name condition_name NOT NULL,
  UNIQUE (patient_id, condition_name)
);

CREATE TABLE caregiver_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  relationship VARCHAR(64) NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE doctor_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  specialty_clinic VARCHAR(150) NOT NULL,
  license_number VARCHAR(80) NOT NULL CHECK (length(trim(license_number)) > 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE link_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  requester_role linked_role NOT NULL,
  status link_request_status NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  responded_at TIMESTAMPTZ
);

CREATE TABLE patient_links (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  linked_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  linked_role linked_role NOT NULL,
  permissions_json JSONB NOT NULL DEFAULT '{
    "glucose_readings": "Allowed",
    "bp_and_weight": "Allowed",
    "medication_data": "Allowed",
    "symptoms_and_meals": "Allowed",
    "reports_and_ai": "Ask first"
  }'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  revoked_at TIMESTAMPTZ
);
