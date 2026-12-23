CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TYPE user_role AS ENUM ('Patient', 'Caregiver', 'Doctor');
CREATE TYPE condition_name AS ENUM ('Diabetes', 'Hypertension', 'Asthma', 'HeartFailure', 'COPD');
CREATE TYPE link_request_status AS ENUM ('pending', 'approved', 'declined');
CREATE TYPE linked_role AS ENUM ('Caregiver', 'Doctor');
CREATE TYPE vital_type AS ENUM ('glucose', 'bp', 'weight', 'spo2', 'pef', 'pulse', 'resp_rate');
CREATE TYPE vital_source AS ENUM ('manual', 'voice', 'device_sync');
CREATE TYPE med_log_status AS ENUM ('scheduled', 'taken', 'missed');
CREATE TYPE alert_severity AS ENUM ('Critical', 'Warning', 'Reminder');
CREATE TYPE notification_target_role AS ENUM ('Patient', 'Caregiver', 'Doctor', 'All');
CREATE TYPE plan_change_entity AS ENUM ('plan', 'medication');
CREATE TYPE checkin_feeling AS ENUM ('Good', 'Okay', 'Not well');
CREATE TYPE symptom_severity AS ENUM ('Mild', 'Moderate', 'Severe');
CREATE TYPE activity_intensity AS ENUM ('Low', 'Moderate', 'High');
CREATE TYPE ai_sender AS ENUM ('user', 'assistant');

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash TEXT,
  google_id VARCHAR(255) UNIQUE,
  role user_role,
  full_name VARCHAR(150) NOT NULL,
  phone VARCHAR(32),
  language VARCHAR(10) NOT NULL DEFAULT 'en',
  timezone VARCHAR(64) NOT NULL DEFAULT 'Africa/Cairo',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE refresh_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash CHAR(64) NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE password_reset_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash CHAR(64) NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE push_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT NOT NULL UNIQUE,
  platform VARCHAR(20) NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
