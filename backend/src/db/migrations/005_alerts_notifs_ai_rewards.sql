CREATE TABLE alerts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  reading_id UUID REFERENCES vital_readings(id) ON DELETE SET NULL,
  symptom_log_id UUID REFERENCES symptom_logs(id) ON DELETE SET NULL,
  checkin_id UUID REFERENCES daily_checkins(id) ON DELETE SET NULL,
  severity alert_severity NOT NULL,
  title VARCHAR(180) NOT NULL,
  detail TEXT NOT NULL,
  patient_acknowledged_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target_role notification_target_role NOT NULL,
  category VARCHAR(50) NOT NULL,
  title VARCHAR(180) NOT NULL,
  detail TEXT NOT NULL,
  metadata_json JSONB,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE report_exports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  token VARCHAR(64) NOT NULL UNIQUE,
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  requested_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  range VARCHAR(20) NOT NULL CHECK (range IN ('daily', 'weekly', 'monthly', 'quarterly')),
  format VARCHAR(10) NOT NULL CHECK (format IN ('pdf', 'json')),
  file_path TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE ai_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  sender ai_sender NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE badges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(64) NOT NULL UNIQUE,
  title VARCHAR(120) NOT NULL,
  subtitle TEXT NOT NULL,
  criteria_json JSONB NOT NULL
);

CREATE TABLE user_badges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
  earned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (patient_id, badge_id)
);

CREATE TABLE reward_offers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(150) NOT NULL,
  partner_name VARCHAR(120) NOT NULL,
  points_cost INTEGER NOT NULL CHECK (points_cost > 0),
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE reward_redemptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE,
  offer_id UUID NOT NULL REFERENCES reward_offers(id) ON DELETE RESTRICT,
  points_spent INTEGER NOT NULL CHECK (points_spent > 0),
  voucher_code VARCHAR(32) NOT NULL UNIQUE,
  redeemed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
