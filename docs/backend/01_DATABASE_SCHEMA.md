# 01 — PostgreSQL Database Schema & SQL Migration Specification

> **Database Engine:** PostgreSQL 15+  
> **Driver & Migrations:** `pg` (`node-postgres` Pool) + numbered SQL files in `src/db/migrations/` executed by `src/db/migrate.js` (tracked in `schema_migrations`).  
> **Repository Rule:** Every SQL query lives in `src/modules/<module>/<module>.repository.js` using parameterized `$1, $2` queries.  
> **Naming Convention:** `snake_case` for all tables, columns, enums, and constraints. UUID v4 primary keys (`gen_random_uuid()` via `pgcrypto`). All timestamps stored in UTC (`TIMESTAMPTZ`).

---

## 1. Schema Summary & Additions Beyond Draft ERD

All 24 core tables from `COMPLETE_SYSTEM_WORKFLOW_EN.md` (Section 10) are preserved with exact column names, plus **5 operational support tables** (29 tables total) and **4 linking columns** required for real-world authentication, BLE deduplication, timezone-aware streaks, secured report downloads, and symptom-to-alert escalation:

- **Operational Support Tables (5):**
  1. `refresh_tokens` — Supports `POST /auth/refresh` token rotation and `POST /auth/logout` revocation.
  2. `password_reset_tokens` — Supports `POST /auth/forgot-password` and `POST /auth/reset-password` (hashed OTP/token with 15-min expiry).
  3. `push_tokens` — Stores FCM device tokens per user for Push Notifications.
  4. `checkin_questions` — Stores the shared multilingual check-in question bank (`en`, `ar`) so `GET /checkins/questions` returns texts in `users.language`.
  5. `report_exports` — Tracks generated PDF/JSON exports with short-lived tokens so `GET /reports/exports/:token` enforces `ConsentGuard` before streaming files.
- **Operational Linking Columns (4):**
  1. `users.timezone` (`VARCHAR(64) DEFAULT 'Africa/Cairo'`) — Required for patient-timezone daily check-ins, daily medication schedules, and streak resets.
  2. `vital_readings.device_id` (nullable FK -> `connected_devices.id`) + partial unique index `(device_id, recorded_at) WHERE device_id IS NOT NULL` — Enforces BLE sync deduplication.
  3. `symptom_logs.reading_id` (nullable FK -> `vital_readings.id`) — Enables `POST /symptoms` to upgrade a related low-BP or HF Warning alert to Critical.
  4. `alerts.symptom_log_id` & `alerts.checkin_id` (nullable FKs) — Links non-vital alerts back to the symptom or check-in that triggered/escalated them.

---

## 2. Migration File Organization (`src/db/migrations/`)

| Migration File | Contents |
|---|---|
| `001_enums_and_auth.sql` | `pgcrypto` extension, all 14 `CREATE TYPE` enums, `users`, `refresh_tokens`, `password_reset_tokens`, `push_tokens` |
| `002_profiles_and_consent.sql` | `patient_profiles`, `patient_conditions`, `caregiver_profiles`, `doctor_profiles`, `link_requests`, `patient_links` |
| `003_plans_vitals_devices.sql` | `follow_up_plans`, `plan_change_log`, `connected_devices`, `vital_readings` |
| `004_meds_checkins_lifestyle.sql` | `medications`, `medication_logs`, `checkin_questions`, `daily_checkins`, `symptom_logs`, `meal_logs`, `activity_logs` |
| `005_alerts_notifs_ai_rewards.sql` | `alerts`, `notifications`, `report_exports`, `ai_messages`, `badges`, `user_badges`, `reward_offers`, `reward_redemptions` |
| `006_indexes.sql` | All partial unique indexes and query performance indexes |

---

## 3. PostgreSQL Enums (`001_enums_and_auth.sql`)

```sql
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
```

---

## 4. Complete Table Specifications (29 Tables)

### 4.1 Auth, Users & Role Profiles

#### `users`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `email` | `VARCHAR(255)` | `UNIQUE NOT NULL` | Stored lowercased & trimmed |
| `password_hash` | `TEXT` | `NULLABLE` | Required unless `google_id` is set (`bcryptjs` cost >= 10) |
| `google_id` | `VARCHAR(255)` | `UNIQUE NULLABLE` | Google `sub` identifier |
| `role` | `user_role` | `NULLABLE` | `NULL` immediately after register until `POST /users/role` |
| `full_name` | `VARCHAR(150)` | `NOT NULL` | |
| `phone` | `VARCHAR(32)` | `NULLABLE` | Used for emergency SMS or profile contact |
| `language` | `VARCHAR(10)` | `NOT NULL DEFAULT 'en'` | `'en'` or `'ar'` |
| `timezone` | `VARCHAR(64)` | `NOT NULL DEFAULT 'Africa/Cairo'` | IANA timezone name for daily check-in, meds & streaks |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `refresh_tokens`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `user_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `token_hash` | `CHAR(64)` | `UNIQUE NOT NULL` | SHA-256 hash of refresh token |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | e.g., `NOW() + INTERVAL '30 days'` |
| `revoked_at` | `TIMESTAMPTZ` | `NULLABLE` | Set on rotation or `POST /auth/logout` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `login_otps`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `user_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `token_hash` | `CHAR(64)` | `NOT NULL` | SHA-256 hash of 6-digit email login OTP |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | 10 minutes TTL |
| `used_at` | `TIMESTAMPTZ` | `NULLABLE` | Set on successful `POST /auth/login/verify-otp` or superseded login |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `password_reset_tokens`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `user_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `token_hash` | `CHAR(64)` | `UNIQUE NOT NULL` | SHA-256 hash of 6-digit OTP or reset token |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | 15 minutes TTL |
| `used_at` | `TIMESTAMPTZ` | `NULLABLE` | Set once password is reset |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `push_tokens`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `user_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `fcm_token` | `TEXT` | `UNIQUE NOT NULL` | Firebase Cloud Messaging token |
| `platform` | `VARCHAR(20)` | `NOT NULL` | `'android'`, `'ios'`, or `'web'` |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `patient_profiles`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `user_id` | `UUID` | `PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE` | 1:1 with `users` where `role = 'Patient'` |
| `dob` | `DATE` | `NOT NULL` | Used to compute `age` |
| `gender` | `VARCHAR(20)` | `NULLABLE` | `'Male'`, `'Female'`, `'Unspecified'` (for hydration target) |
| `height_cm` | `DOUBLE PRECISION` | `NOT NULL CHECK (height_cm BETWEEN 40 AND 260)` | |
| `weight_kg` | `DOUBLE PRECISION` | `NOT NULL CHECK (weight_kg BETWEEN 10 AND 400)` | Updated when latest weight vital is logged |
| `emergency_contact` | `VARCHAR(32)` | `NULLABLE` | Optional phone number |
| `share_code` | `CHAR(6)` | `UNIQUE NOT NULL` | Unique 6-digit numeric string, e.g. `'482915'` |
| `diabetes_type` | `VARCHAR(32)` | `NULLABLE` | `'Type 1'`, `'Type 2'`, or `NULL` (skipped / non-diabetic) |
| `pef_personal_best` | `INTEGER` | `NULLABLE CHECK (pef_personal_best BETWEEN 50 AND 900)` | L/min; Asthma only |
| `points` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (points >= 0)` | Locked via `FOR UPDATE` on redemption |
| `streak_days` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (streak_days >= 0)` | |
| `last_streak_date` | `DATE` | `NULLABLE` | Last local date (in `users.timezone`) an activity counted |
| `emergency_alerts_auto_share` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Controls automatic Critical SMS+Push to Caregiver |

#### `patient_conditions`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `condition_name` | `condition_name` | `NOT NULL` | |
| **Unique** | | `UNIQUE (patient_id, condition_name)` | Prevents duplicate condition rows |

#### `caregiver_profiles`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `user_id` | `UUID` | `PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE` | |
| `relationship` | `VARCHAR(64)` | `NOT NULL` | e.g., `'Spouse'`, `'Son'`, `'Daughter'`, `'Nurse'` |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `doctor_profiles`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `user_id` | `UUID` | `PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE` | |
| `specialty_clinic` | `VARCHAR(150)` | `NOT NULL` | |
| `license_number` | `VARCHAR(80)` | `NOT NULL CHECK (length(trim(license_number)) > 0)` | **REQUIRED** |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

---

### 4.2 Consent, Linking & Follow-Up Plans

#### `link_requests`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `requester_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `requester_role` | `linked_role` | `NOT NULL` | `'Caregiver'` or `'Doctor'` |
| `status` | `link_request_status` | `NOT NULL DEFAULT 'pending'` | `'pending' \| 'approved' \| 'declined'` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |
| `responded_at` | `TIMESTAMPTZ` | `NULLABLE` | |
| **Partial Index** | | `UNIQUE (patient_id, requester_id) WHERE status = 'pending'` | Allows retry after `declined`; blocks duplicate `pending` (`409`) |

#### `patient_links`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `linked_user_id` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `linked_role` | `linked_role` | `NOT NULL` | `'Caregiver'` or `'Doctor'` |
| `permissions_json` | `JSONB` | `NOT NULL` | Default below |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |
| `revoked_at` | `TIMESTAMPTZ` | `NULLABLE` | `NULL` means active |
| **Partial Index** | | `UNIQUE (patient_id, linked_user_id) WHERE revoked_at IS NULL` | Fast `ConsentGuard` lookup |

Default `permissions_json` created on approval:
```json
{
  "glucose_readings": "Allowed",
  "bp_and_weight": "Allowed",
  "medication_data": "Allowed",
  "symptoms_and_meals": "Allowed",
  "reports_and_ai": "Ask first"
}
```

#### `follow_up_plans`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `patient_id` | `UUID` | `PRIMARY KEY REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | 1 active plan per patient |
| `doctor_id` | `UUID` | `NULLABLE REFERENCES doctor_profiles(user_id) ON DELETE SET NULL` | Last Doctor who configured the plan |
| `glucose_high` | `INTEGER` | `NULLABLE` | Default when NULL: `250` mg/dL |
| `glucose_critical_low` | `INTEGER` | `NULLABLE` | Default when NULL: `54` mg/dL |
| `glucose_low` | `INTEGER` | `NULLABLE` | Default when NULL: `70` mg/dL |
| `tir_high` | `INTEGER` | `NULLABLE` | Default when NULL: `180` mg/dL |
| `bp_systolic_high` | `INTEGER` | `NULLABLE` | Default when NULL: `180` mmHg |
| `bp_diastolic_high` | `INTEGER` | `NULLABLE` | Default when NULL: `120` mmHg |
| `bp_systolic_low` | `INTEGER` | `NULLABLE` | Default when NULL: `90` mmHg |
| `bp_diastolic_low` | `INTEGER` | `NULLABLE` | Default when NULL: `60` mmHg |
| `spo2_critical_low` | `INTEGER` | `NULLABLE` | Default when NULL: `88` (COPD) / `90` (non-COPD) |
| `pef_yellow_percent` | `INTEGER` | `NULLABLE` | Default when NULL: `80` (%) |
| `pef_red_percent` | `INTEGER` | `NULLABLE` | Default when NULL: `50` (%) |
| `hf_weight_gain_24h_kg` | `DOUBLE PRECISION` | `NULLABLE` | Default when NULL: `1.0` kg |
| `hf_weight_gain_7d_kg` | `DOUBLE PRECISION` | `NULLABLE` | Default when NULL: `2.3` kg |
| `fluid_limit_liters` | `DOUBLE PRECISION` | `NULLABLE` | Overrides default hydration target when set |
| `checkin_required` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | |
| `notify_caregiver` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | |
| `plan_notes` | `TEXT` | `NULLABLE` | |
| `follow_up_tasks` | `JSONB` | `NOT NULL DEFAULT '[]'::jsonb` | Array of strings |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `plan_change_log`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `doctor_id` | `UUID` | `NOT NULL REFERENCES doctor_profiles(user_id) ON DELETE RESTRICT` | |
| `entity` | `plan_change_entity` | `NOT NULL` | `'plan'` or `'medication'` |
| `entity_id` | `UUID` | `NOT NULL` | `patient_id` (for plan) or `medication_id` |
| `changes_json` | `JSONB` | `NOT NULL` | `{ "before": {...}, "after": {...} }` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

---

### 4.3 Clinical Tracking: Vitals, Devices, Medications, Check-ins, Symptoms & Lifestyle

#### `connected_devices`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `name` | `VARCHAR(120)` | `NOT NULL` | e.g. `'Accu-Chek Guide'` |
| `device_type` | `VARCHAR(80)` | `NOT NULL` | `'Glucometer'`, `'Blood Pressure Monitor'`, `'Smart Scale'`, `'Pulse Oximeter'`, `'Smartwatch'` |
| `connected` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | |
| `last_synced_at` | `TIMESTAMPTZ` | `NULLABLE` | |

#### `vital_readings`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | |
| `device_id` | `UUID` | `NULLABLE REFERENCES connected_devices(id) ON DELETE SET NULL` | Set when `source = 'device_sync'` |
| `vital_type` | `vital_type` | `NOT NULL` | `'glucose' \| 'bp' \| 'weight' \| 'spo2' \| 'pef' \| 'pulse' \| 'resp_rate'` |
| `value_primary` | `DOUBLE PRECISION` | `NOT NULL` | Systolic for `bp`, primary measurement for others |
| `value_secondary` | `DOUBLE PRECISION` | `NULLABLE` | Diastolic for `bp` |
| `tag` | `VARCHAR(64)` | `NULLABLE` | e.g. `'Fasting'`, `'After meal'`, `'Bedtime'`, `'Quick log'` |
| `note` | `TEXT` | `NULLABLE` | |
| `source` | `vital_source` | `NOT NULL DEFAULT 'manual'` | `'manual' \| 'voice' \| 'device_sync'` |
| `status` | `VARCHAR(64)` | `NOT NULL` | Server-computed status |
| `recorded_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |
| **Partial Index** | | `UNIQUE (device_id, recorded_at) WHERE device_id IS NOT NULL` | Prevents duplicate BLE device sync readings |

#### `medications` & `medication_logs`
- `medications`: `id (UUID PK)`, `patient_id (FK)`, `name`, `dose`, `form`, `repeat_rule`, `times_json (JSONB)`, `reminder_enabled (BOOLEAN DEFAULT TRUE)`, `is_active (BOOLEAN DEFAULT TRUE)`, `last_modified_by (FK -> users NULLABLE)`, `last_modified_at (TIMESTAMPTZ NULLABLE)`, `created_at (TIMESTAMPTZ DEFAULT NOW())`.
- `medication_logs`: `id (UUID PK)`, `medication_id (FK -> medications ON DELETE CASCADE)`, `patient_id (FK)`, `scheduled_at (TIMESTAMPTZ NOT NULL)`, `status (med_log_status DEFAULT 'scheduled')`, `taken_at (TIMESTAMPTZ NULLABLE)`, `UNIQUE (medication_id, scheduled_at)`.

#### `checkin_questions` & `daily_checkins`
- `checkin_questions`: `question_id (VARCHAR(64) PK)`, `applies_to (JSONB NOT NULL)`, `options_json (JSONB NOT NULL)`, `red_flag_answer (VARCHAR(32) NOT NULL)`, `text_en (TEXT NOT NULL)`, `text_ar (TEXT NOT NULL)`, `display_order (INTEGER NOT NULL)`.
- `daily_checkins`: `id (UUID PK)`, `patient_id (FK)`, `feeling (checkin_feeling NOT NULL)`, `answers_json (JSONB NOT NULL)`, `note (TEXT NULLABLE)`, `checkin_date (DATE NOT NULL)`, `created_at (TIMESTAMPTZ DEFAULT NOW())`, `UNIQUE (patient_id, checkin_date)`.

#### `symptom_logs`, `meal_logs`, `activity_logs`
- `symptom_logs`: `id (UUID PK)`, `patient_id (FK)`, `reading_id (UUID NULLABLE FK -> vital_readings ON DELETE SET NULL)`, `symptoms_json (JSONB NOT NULL)`, `severity (symptom_severity NOT NULL)`, `note (TEXT NULLABLE)`, `recorded_at (TIMESTAMPTZ DEFAULT NOW())`.
- `meal_logs`: `id (UUID PK)`, `patient_id (FK)`, `meal_type (VARCHAR(40) NOT NULL)`, `items (TEXT NOT NULL)`, `carbs (VARCHAR(32) NULLABLE)`, `hydration_liters (DOUBLE PRECISION NULLABLE CHECK (hydration_liters >= 0 AND hydration_liters <= 15))`, `recorded_at (TIMESTAMPTZ DEFAULT NOW())`.
- `activity_logs`: `id (UUID PK)`, `patient_id (FK)`, `activity_name (VARCHAR(120) NOT NULL)`, `duration_min (INTEGER DEFAULT 0 CHECK (duration_min >= 0 AND duration_min <= 1440))`, `intensity (activity_intensity DEFAULT 'Moderate')`, `sleep_hours (DOUBLE PRECISION NULLABLE CHECK (sleep_hours >= 0 AND sleep_hours <= 24))`, `recorded_at (TIMESTAMPTZ DEFAULT NOW())`.

---

### 4.4 Alerts, Notifications, Exports, AI & Gamification

#### `alerts`
`id (UUID PK)`, `patient_id (FK)`, `reading_id (UUID NULLABLE FK -> vital_readings ON DELETE SET NULL)`, `symptom_log_id (UUID NULLABLE FK -> symptom_logs ON DELETE SET NULL)`, `checkin_id (UUID NULLABLE FK -> daily_checkins ON DELETE SET NULL)`, `severity (alert_severity NOT NULL)`, `title (VARCHAR(180) NOT NULL)`, `detail (TEXT NOT NULL)`, `patient_acknowledged_at (TIMESTAMPTZ NULLABLE)`, `created_at (TIMESTAMPTZ DEFAULT NOW())`.

#### `notifications`
`id (UUID PK)`, `user_id (FK -> users ON DELETE CASCADE)`, `target_role (notification_target_role NOT NULL)`, `category (VARCHAR(50) NOT NULL)`, `title (VARCHAR(180) NOT NULL)`, `detail (TEXT NOT NULL)`, `metadata_json (JSONB NULLABLE)`, `is_read (BOOLEAN DEFAULT FALSE)`, `created_at (TIMESTAMPTZ DEFAULT NOW())`.

#### `report_exports`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY DEFAULT gen_random_uuid()` | |
| `token` | `VARCHAR(64)` | `UNIQUE NOT NULL` | Random hex token for `GET /reports/exports/:token` |
| `patient_id` | `UUID` | `NOT NULL REFERENCES patient_profiles(user_id) ON DELETE CASCADE` | Used for `ConsentGuard` verification on download |
| `requested_by` | `UUID` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | |
| `range` | `VARCHAR(20)` | `NOT NULL` | `'daily'`, `'weekly'`, `'monthly'`, `'quarterly'` |
| `format` | `VARCHAR(10)` | `NOT NULL` | `'pdf'` or `'json'` |
| `file_path` | `TEXT` | `NOT NULL` | Path under `storage/exports/` |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | e.g., `NOW() + INTERVAL '1 hour'` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` | |

#### `ai_messages`, `badges`, `user_badges`, `reward_offers`, `reward_redemptions`
- `ai_messages`: `id (UUID PK)`, `patient_id (FK)`, `sender (ai_sender NOT NULL)`, `content (TEXT NOT NULL)`, `created_at (TIMESTAMPTZ DEFAULT NOW())`.
- `badges`: `id (UUID PK)`, `code (VARCHAR(64) UNIQUE NOT NULL)`, `title`, `subtitle`, `criteria_json (JSONB NOT NULL)`.
- `user_badges`: `id (UUID PK)`, `patient_id (FK)`, `badge_id (FK)`, `earned_at (TIMESTAMPTZ DEFAULT NOW())`, `UNIQUE (patient_id, badge_id)`.
- `reward_offers`: `id (UUID PK)`, `title`, `partner_name`, `points_cost (INTEGER CHECK (points_cost > 0))`, `is_active (BOOLEAN DEFAULT TRUE)`.
- `reward_redemptions`: `id (UUID PK)`, `patient_id (FK)`, `offer_id (FK)`, `points_spent (INTEGER NOT NULL)`, `voucher_code (VARCHAR(32) UNIQUE NOT NULL)`, `redeemed_at (TIMESTAMPTZ DEFAULT NOW())`.

---

## 5. Required PostgreSQL Indexes (`006_indexes.sql`)

```sql
CREATE UNIQUE INDEX uq_link_requests_pending ON link_requests (patient_id, requester_id) WHERE status = 'pending';
CREATE UNIQUE INDEX uq_patient_links_active ON patient_links (patient_id, linked_user_id) WHERE revoked_at IS NULL;
CREATE UNIQUE INDEX uq_vital_readings_device_time ON vital_readings (device_id, recorded_at) WHERE device_id IS NOT NULL;

CREATE INDEX idx_patient_links_linked_user ON patient_links (linked_user_id) WHERE revoked_at IS NULL;
CREATE INDEX idx_vital_readings_patient_type_time ON vital_readings (patient_id, vital_type, recorded_at DESC);
CREATE INDEX idx_vital_readings_patient_time ON vital_readings (patient_id, recorded_at DESC);
CREATE INDEX idx_med_logs_cron_due ON medication_logs (status, scheduled_at) WHERE status = 'scheduled';
CREATE INDEX idx_med_logs_patient_time ON medication_logs (patient_id, scheduled_at DESC);
CREATE INDEX idx_alerts_patient_severity_time ON alerts (patient_id, severity, created_at DESC);
CREATE INDEX idx_alerts_reading_id ON alerts (reading_id) WHERE reading_id IS NOT NULL;
CREATE INDEX idx_alerts_unack_critical ON alerts (patient_id) WHERE severity = 'Critical' AND patient_acknowledged_at IS NULL;
CREATE INDEX idx_notifications_user_unread ON notifications (user_id, is_read, created_at DESC);
CREATE INDEX idx_plan_change_log_patient ON plan_change_log (patient_id, created_at DESC);
CREATE INDEX idx_ai_messages_patient_time ON ai_messages (patient_id, created_at DESC);
CREATE INDEX idx_report_exports_expires ON report_exports (expires_at);
```

---

## 6. Mandatory Idempotent Seed Data (`src/db/seed.js`)

Using `INSERT ... ON CONFLICT (...) DO UPDATE`:
1. **`checkin_questions`**: All 11 shared questions from Section 6.1 of `COMPLETE_SYSTEM_WORKFLOW_EN.md` with `text_en` and `text_ar`.
2. **`badges`**: `STREAK_7`, `TARGET_MASTER`, `CHECKIN_PRO`, `ACTIVITY_HERO`.
3. **`reward_offers`**: Initial partner offers (`500`, `750`, `1000` points).
