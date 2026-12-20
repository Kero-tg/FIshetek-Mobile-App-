# 04 — Backend Team Split, Sprint Plan & AI-Executable Task Breakdown

> **Purpose:** Work breakdown for a **multi-developer Backend team** using **Node.js + JavaScript (ESM) + Express + PostgreSQL (`pg`)**, structured into **modules** (`routes -> validator -> controller -> service -> repository` for SQL queries) + shared `middleware`, `db`, and `jobs`. Every ticket maps directly to AI prompts governed by [AGENTS.md](./AGENTS.md).

---

## 1. Team Topology (4 Parallel Tracks)

Designed for **4 Backend Developers** (for 3 devs, merge Track C's Lifestyle/Symptoms into Track B; for 2 devs, pair A+D and B+C):

| Track | Owner Role | Modules & Core Directories Owned | Key Dependencies |
|---|---|---|---|
| **Track A** | Dev 1 (Lead / Platform, Auth & Consent) | `src/app.js`, `src/server.js`, `src/db/*`, `src/middleware/*`, `src/utils/*`, modules: `auth`, `users`, `profiles`, `links` | Starts Day 1 (Phase 0 unblocks everyone) |
| **Track B** | Dev 2 (Vitals, Alert Engine & Notifications) | Modules: `notifications` (+ `dispatcher.service.js`), `alerts` (+ `alertEngine.service.js`), `vitals`, `devices` | Needs Phase 0 (`BE-001`–`BE-003`) |
| **Track C** | Dev 3 (Meds, Cron, Check-ins & Symptoms) | Modules: `medications`, `checkins`, `symptoms`, `lifestyle`, `src/jobs/missedDoseWorker.js`, `src/jobs/dailyScheduleWorker.js` | Needs Phase 0 + `alertEngine` interface (`BE-011`) |
| **Track D** | Dev 4 (Doctor, Reports, AI & Rewards) | Modules: `doctor`, `reports`, `ai`, `rewards` (+ `gamification.service.js`), `src/jobs/dailyStreakWorker.js` | Needs Phase 0 + `dispatcher` (`BE-010`) |

> **Merge Conflict Prevention:** Every developer owns completely separate module directories under `src/modules/<module>/` and separate integration test files under `tests/integration/`. Only **Track A** owns `src/db/migrations/*` and `src/middleware/*` during Phase 0; `src/routes.js` only adds one `router.use(...)` line per module.

---

## 2. Execution Phases & Dependency Flow

```mermaid
flowchart TD
    P0["Phase 0: Foundation Lock (Track A)\nBE-001 Repo & Express · BE-002 SQL Migrations & Seed · BE-003 Core Middleware & Test Helpers"]
    
    P0 --> TA["Phase 1 — Track A\nBE-004 Auth & Users\nBE-005 Profiles & Conditions\nBE-006 Links & Consent"]
    P0 --> TB["Phase 1 — Track B\nBE-010 Dispatcher (FCM/SMS)\nBE-011 Alert Engine\nBE-012 Vitals Module\nBE-013 BLE Devices Module\nBE-014 Alerts Module"]
    P0 --> TC["Phase 1 — Track C\nBE-015 Medications Module\nBE-016 Missed-Dose & Schedule Crons\nBE-017 Check-ins Module\nBE-018 Symptoms Module\nBE-019 Lifestyle Module"]
    P0 --> TD["Phase 1 — Track D\nBE-020 Gamification & Streak Cron\nBE-021 Rewards Module (FOR UPDATE)\nBE-022 Doctor Plan Module\nBE-023 Doctor Meds + Audit\nBE-024 Reports & Export Module\nBE-025 AI Assistant Module"]

    TB -. alertEngine interface .-> TC
    TB -. dispatcher interface .-> TD
    TD -. gamification interface .-> TB
    TD -. gamification interface .-> TC

    TA --> P2["Phase 2: Cross-Track Integration & Mandatory Test Suite\nBE-026 RBAC/ConsentGuard Matrix · BE-027 Clinical Edge Cases · BE-028 Concurrency & Cron Tests"]
    TB --> P2
    TC --> P2
    TD --> P2

    P2 --> P3["Phase 3: Staging & Mobile Handoff\nBE-029 Docker & CI · BE-030 OpenAPI Spec & Flutter Integration Checklist"]
```

---

## 3. Detailed Tickets, Exact File Scope & AI Agent Prompts

### Phase 0 — Foundation Lock (Track A Lead — Do First)

#### `BE-001` — Project Bootstrap, Express App, Config & Utilities
- **Track:** A | **Priority:** P0 | **Depends on:** None
- **Files:** `package.json`, `.env.example`, `eslint.config.js`, `vitest.config.js`, `src/app.js`, `src/server.js`, `src/routes.js`, `src/config/env.js`, `src/config/clinicalDefaults.js`, `src/constants/enums.js`, `src/constants/errorCodes.js`, `src/constants/checkinQuestions.js`, `src/utils/appError.js`, `src/utils/asyncHandler.js`, `src/utils/pagination.js`, `src/utils/timezone.js`
- **Acceptance Criteria:**
  - ESM Node.js JavaScript setup (`"type": "module"`, zero TypeScript).
  - `src/app.js` exports Express app (`helmet`, `cors`, `express.json({ limit: '1mb' })`, `/health`, `/api/v1` router, 404 handler, `errorHandler`); `src/server.js` handles port binding + graceful `SIGTERM`/`SIGINT`.
  - `clinicalDefaults.js` implements `resolvePlanThresholds(plan, conditionsSet)` per `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 2.1.
- **AI Prompt:**
  > Read `AGENTS.md` and `docs/backend/README.md`. Implement `BE-001`: initialize the Node.js ESM JavaScript Express project (`package.json`, `.env.example`, `eslint.config.js`, `vitest.config.js`, `src/app.js`, `src/server.js`, `src/routes.js`, `src/config/env.js`, `src/config/clinicalDefaults.js`, `src/constants/*`, `src/utils/*`). Ensure `npm run lint` and a `/health` Supertest smoke test pass.

#### `BE-002` — PostgreSQL Pool, Transaction Wrapper, SQL Migrations & Seed
- **Track:** A | **Priority:** P0 | **Depends on:** `BE-001`
- **Files:** `src/db/pool.js`, `src/db/transaction.js`, `src/db/migrate.js`, `src/db/seed.js`, `src/db/migrations/001_enums_and_auth.sql` through `006_indexes.sql`
- **Acceptance Criteria:**
  - `pool.js` exports configured `pg.Pool`; `transaction.js` exports `withTransaction(async (client) => ...)` with `BEGIN` / `COMMIT` / `ROLLBACK`.
  - SQL migrations `001`–`006` create all 29 tables, 14 enums, check constraints, and partial unique indexes from `01_DATABASE_SCHEMA.md`.
  - `migrate.js` tracks applied migrations in `schema_migrations`; `seed.js` idempotently seeds all 11 `checkin_questions` (`en` + `ar`), 4 `badges`, and sample `reward_offers`.
- **AI Prompt:**
  > Read `AGENTS.md` and `docs/backend/01_DATABASE_SCHEMA.md`. Implement `BE-002`: create `src/db/pool.js`, `src/db/transaction.js`, `src/db/migrate.js`, numbered SQL migrations `001`–`006` covering all 29 tables and indexes, and idempotent `src/db/seed.js`. Verify `npm run db:migrate` and `npm run db:seed` against PostgreSQL.

#### `BE-003` — Core Middleware (`errorHandler`, `validate`, `authGuard`, `roleGuard`, `consentGuard`) & Test Fixtures
- **Track:** A | **Priority:** P0 | **Depends on:** `BE-002`
- **Files:** `src/middleware/errorHandler.js`, `src/middleware/validate.js`, `src/middleware/authGuard.js`, `src/middleware/roleGuard.js`, `src/middleware/consentGuard.js`, `src/middleware/rateLimiter.js`, `src/middleware/requestLogger.js`, `tests/helpers/testDb.js`, `tests/helpers/fixtures.js`, `tests/unit/consentGuard.test.js`
- **Acceptance Criteria:**
  - `errorHandler` maps `AppError`, `ZodError` -> `422`, and PostgreSQL codes (`23505` -> `409`, `23503` -> `400`, `23514` -> `422`, `22P02` -> `400`) to unified error envelope.
  - `consentGuard` enforces Rule 1 & Rule 2 (`Ask first` = `403`, Caregiver write = `403`, revoked link = `403`, Doctor write only on plan/meds).
  - Unit tests cover every branch of `consentGuard` and `errorHandler`.
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Section 1, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 1. Implement `BE-003`: all shared middleware in `src/middleware/*` plus `tests/helpers/testDb.js` and `tests/helpers/fixtures.js`. Write unit tests in `tests/unit/consentGuard.test.js` verifying `Ask first` = 403, revoked link = 403, Caregiver write = 403, and Doctor unauthorized write = 403.

---

### Phase 1 — Track A: Auth, Users, Profiles & Consent Loop

#### `BE-004` — `auth` & `users` Modules (Auth, Refresh Rotation, Google Sign-In, Reset Password, Preferences)
- **Track:** A | **Priority:** P1 | **Depends on:** `BE-003`
- **Files:** `src/modules/auth/auth.{routes,validator,controller,service,repository}.js`, `src/modules/users/users.{routes,validator,controller,service,repository}.js`, `tests/integration/auth.test.js`
- **Endpoints:** `POST /auth/register`, `POST /auth/login`, `POST /auth/google`, `POST /auth/refresh`, `POST /auth/logout`, `POST /auth/forgot-password`, `POST /auth/reset-password`, `GET /auth/me`, `POST /users/role`, `PATCH /users/preferences`, `POST/DELETE /users/push-token`
- **Acceptance Criteria:**
  - All SQL queries isolated inside `auth.repository.js` and `users.repository.js`.
  - Passwords hashed with `bcryptjs`; `password_hash` never serialized.
  - Refresh token rotation revokes old SHA-256 hash in `refresh_tokens`; `reset-password` validates 15m OTP and revokes active refresh tokens.
  - `GET /auth/me` returns `{ user, role, profile_complete, conditions_complete, conditions, diabetes_type, share_code, invite_link, unread_count }`.
- **AI Prompt:**
  > Read `AGENTS.md` (Section 4 5-layer pattern) and `02_API_CONTRACT.md` Sections 2.1 & 3. Implement `BE-004` (`src/modules/auth/*` and `src/modules/users/*`) keeping all SQL queries in `*.repository.js`. Write Supertest integration tests in `tests/integration/auth.test.js`.

#### `BE-005` — `profiles` Module (Patient, Caregiver & Doctor Profiles + Share Code + Conditions)
- **Track:** A | **Priority:** P1 | **Depends on:** `BE-004`
- **Files:** `src/modules/profiles/profiles.{routes,validator,controller,service,repository}.js`, `src/utils/shareCode.js`, `tests/integration/profiles.test.js`
- **Endpoints:** `PUT /patients/profile`, `PUT /patients/conditions`, `PUT /caregivers/profile`, `PUT /doctors/profile`
- **Acceptance Criteria:**
  - `PUT /patients/profile` generates unique 6-digit `share_code` with collision retry + returns `invite_link`.
  - `PUT /patients/conditions` validates 5 enum conditions and optional `diabetes_type`.
  - `PUT /doctors/profile` enforces non-blank `license_number` (`422` if missing/blank).
- **AI Prompt:**
  > Read `AGENTS.md`, `01_DATABASE_SCHEMA.md` Section 4.1, and `02_API_CONTRACT.md` Section 2.2. Implement `BE-005` (`src/modules/profiles/*` + `src/utils/shareCode.js`). Write integration tests in `tests/integration/profiles.test.js` verifying Doctor missing `license_number` = 422 and cross-role 403s.

#### `BE-006` — `links` Module (Consent Loop, Permissions & Caregiver Patient Roster)
- **Track:** A | **Priority:** P1 | **Depends on:** `BE-005`
- **Files:** `src/modules/links/links.{routes,validator,controller,service,repository}.js`, `tests/integration/links.test.js`
- **Endpoints:** `POST /links/request`, `GET /links/requests`, `POST /links/requests/:id/respond`, `GET /sharing/permissions`, `PATCH /sharing/permissions`, `DELETE /links/:linkId`, `GET /caregiver/patients`
- **Acceptance Criteria:**
  - Invalid `share_code` returns `404 INVALID_SHARE_CODE`; active link returns `409 ALREADY_LINKED`; duplicate pending returns `409`.
  - Approval runs inside `withTransaction` updating `link_requests`, inserting `patient_links` with default permissions (`reports_and_ai: "Ask first"`, other 4 `"Allowed"`), and notifying requester.
  - `DELETE /links/:linkId` sets `revoked_at = NOW()` (`AND patient_id = req.user.id`).
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Sections 2.3 & 3, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 1. Implement `BE-006` (`src/modules/links/*`). Write integration tests in `tests/integration/links.test.js` covering invalid code 404, approval, decline retry, permission updates, and immediate 403 after revocation.

---

### Phase 1 — Track B: Vitals, Devices, Alert Engine & Notifications

#### `BE-010` — `notifications` Module & Dispatcher (`In-App + FCM + SMS + Email`)
- **Track:** B | **Priority:** P1 | **Depends on:** `BE-003`
- **Files:** `src/modules/notifications/notifications.{routes,validator,controller,service,repository}.js`, `src/modules/notifications/dispatcher.service.js`, `tests/integration/notifications.test.js`
- **Endpoints:** `GET /notifications`, `POST /notifications/read-all`
- **Acceptance Criteria:**
  - `notifications.repository.js` handles SQL inserts/queries and recipient token/phone lookups.
  - `dispatcher.service.js` dispatches DB notification + FCM Push + pluggable SMS/Email adapters (mockable in tests).
  - Paginated `GET /notifications` returns `unread_count` + `meta`.
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Section 2.7, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 2.3. Implement `BE-010` (`src/modules/notifications/*`). Write integration tests in `tests/integration/notifications.test.js`.

#### `BE-011` — Clinical Threshold & Alert Engine (`alerts/alertEngine.service.js`)
- **Track:** B | **Priority:** P1 | **Depends on:** `BE-003`, `BE-010`
- **Files:** `src/modules/alerts/alertEngine.service.js`, `src/modules/alerts/alerts.repository.js`, `tests/unit/alertEngine.test.js`
- **Acceptance Criteria:**
  - Evaluates all 7 `vital_type` values using `resolvePlanThresholds(plan, conditionsSet)` (`NULL` fallback to Section 4.1 medical defaults).
  - Low BP returns `follow_up_prompt: "low_bp_symptoms"`. Asthma PEF without `pef_personal_best` returns `needs_personal_best: true` with NO alert. COPD SpO2 `88–92%` produces NO warning.
  - Critical routing notifies Doctor + Caregiver Push/SMS when `notify_caregiver && emergency_alerts_auto_share`.
- **AI Prompt:**
  > Read `AGENTS.md` and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 2. Implement `BE-011`: `alertEngine.service.js` + SQL helpers in `alerts.repository.js`. Write exhaustive boundary unit tests in `tests/unit/alertEngine.test.js`.

#### `BE-012` — `vitals` Module (`POST /vitals`, `GET /vitals`)
- **Track:** B | **Priority:** P1 | **Depends on:** `BE-011`
- **Files:** `src/modules/vitals/vitals.{routes,validator,controller,service,repository}.js`, `tests/integration/vitals.test.js`
- **Acceptance Criteria:**
  - `vitals.validator.js` enforces all 7 clinical ranges (`422`) and `systolic > diastolic` for BP.
  - `POST /vitals` inserts reading, updates `patient_profiles.weight_kg` if `vital_type === 'weight'` is latest, runs `alertEngine`, awards `+10` pts & updates streak.
  - `GET /vitals` enforces `ConsentGuard` (`glucose_readings` / `bp_and_weight` / dynamic filter when `type` omitted).
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Section 2.4, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Sections 1–2. Implement `BE-012` (`src/modules/vitals/*`). Write integration tests in `tests/integration/vitals.test.js` covering 422 ranges, Critical/Warning/Normal flows, Caregiver write 403, and `Ask first` = 403.

#### `BE-013` — `devices` Module (BLE Pairing & Deduplicated Batch Sync)
- **Track:** B | **Priority:** P1 | **Depends on:** `BE-012`
- **Files:** `src/modules/devices/devices.{routes,validator,controller,service,repository}.js`, `tests/integration/devices.test.js`
- **Endpoints:** `GET /devices`, `POST /devices`, `POST /devices/:id/sync`
- **Acceptance Criteria:**
  - `devices.repository.js` checks ownership (`AND patient_id = $patientId`) and uses `ON CONFLICT (device_id, recorded_at) WHERE device_id IS NOT NULL DO NOTHING RETURNING *`.
  - Runs `alertEngine` and awards points ONLY for newly inserted rows.
- **AI Prompt:**
  > Read `AGENTS.md` and `02_API_CONTRACT.md` Section 2.4 (Devices). Implement `BE-013` (`src/modules/devices/*`). Write integration tests in `tests/integration/devices.test.js` proving duplicate sync batches create zero duplicate readings, alerts, or points.

#### `BE-014` — `alerts` Module (Alert Feed & Non-Destructive Dismiss)
- **Track:** B | **Priority:** P1 | **Depends on:** `BE-011`
- **Files:** `src/modules/alerts/alerts.{routes,validator,controller,service,repository}.js`, `tests/integration/alerts.test.js`
- **Endpoints:** `GET /alerts`, `POST /alerts/:id/dismiss`
- **Acceptance Criteria:**
  - `POST /alerts/:id/dismiss` (Patient only, `AND patient_id = req.user.id`) sets `patient_acknowledged_at = NOW()` and NEVER deletes the row.
  - Caregiver/Doctor `GET /alerts` returns alerts across all active links (when `patient_id` omitted) or for `?patient_id=` (`ConsentGuard`), including dismissed alerts.
- **AI Prompt:**
  > Read `AGENTS.md` (Rule 5), `02_API_CONTRACT.md` Section 2.7, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 1. Implement `BE-014` (`src/modules/alerts/*`). Write integration tests in `tests/integration/alerts.test.js` confirming dismissed alerts stay visible to Caregivers and Doctors.

---

### Phase 1 — Track C: Medications, Cron, Check-ins, Symptoms & Lifestyle

#### `BE-015` — `medications` Module (CRUD, Daily Schedule Generator & Idempotent Dose Log)
- **Track:** C | **Priority:** P1 | **Depends on:** `BE-003`
- **Files:** `src/modules/medications/medications.{routes,validator,controller,service,repository}.js`, `tests/integration/medications.test.js`
- **Endpoints:** `GET /medications`, `POST /medications`, `POST /medications/:id/log`, `DELETE /medications/:id`
- **Acceptance Criteria:**
  - `medications.repository.js` implements SQL queries for medications, `INSERT ... ON CONFLICT (medication_id, scheduled_at) DO NOTHING` log generation, and consistent 7-day `adherence_percent`.
  - `POST /medications/:id/log` awards `+10` pts ONLY on first transition to `'taken'`.
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Section 2.5, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 5. Implement `BE-015` (`src/modules/medications/*`). Write integration tests in `tests/integration/medications.test.js` verifying `ConsentGuard`, schedule generation, and idempotent dose logging.

#### `BE-016` — Background Workers: Missed-Dose & Daily Schedule Crons
- **Track:** C | **Priority:** P1 | **Depends on:** `BE-010`, `BE-015`
- **Files:** `src/jobs/index.js`, `src/jobs/missedDoseWorker.js`, `src/jobs/dailyScheduleWorker.js`, `tests/integration/cronWorkers.test.js`
- **Acceptance Criteria:**
  - `missedDoseWorker` runs every 15 min (`*/15 * * * *`), calls `medications.repository.markOverdueDosesMissed(60)` (`UPDATE ... WHERE status = 'scheduled' RETURNING`), creates `Reminder` alert, and notifies Patient + Caregiver + Doctor.
  - Double-running `runMissedDoseSweep()` sends zero duplicate notifications.
- **AI Prompt:**
  > Read `AGENTS.md` (Rule 8) and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 5. Implement `BE-016` (`src/jobs/missedDoseWorker.js`, `dailyScheduleWorker.js`, `index.js`). Export `runMissedDoseSweep()` and write deterministic idempotency tests in `tests/integration/cronWorkers.test.js`.

#### `BE-017` — `checkins` Module (Shared Question Bank & Red Flag Engine)
- **Track:** C | **Priority:** P1 | **Depends on:** `BE-003`, `BE-011`
- **Files:** `src/modules/checkins/checkins.{routes,validator,controller,service,repository}.js`, `tests/integration/checkins.test.js`
- **Endpoints:** `GET /checkins/questions`, `GET /checkins`, `POST /checkins`
- **Acceptance Criteria:**
  - `checkins.repository.js` queries deduplicated questions matching `patient_conditions` in `users.language` (`en`/`ar`).
  - `POST /checkins` rejects duplicate local calendar day (`409 DUPLICATE_CHECKIN`), creates `Warning` on Red Flag or `Critical` when `feeling === 'Not well'` + Red Flag, awards `+15` pts.
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Section 2.6, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 3. Implement `BE-017` (`src/modules/checkins/*`). Write integration tests in `tests/integration/checkins.test.js` verifying multi-condition deduplication, Arabic localization, duplicate-day 409, and Red Flag escalation.

#### `BE-018` — `symptoms` Module (Symptom Logging & Low-BP / HF Alert Escalation)
- **Track:** C | **Priority:** P1 | **Depends on:** `BE-011`, `BE-012`
- **Files:** `src/modules/symptoms/symptoms.{routes,validator,controller,service,repository}.js`, `tests/integration/symptoms.test.js`
- **Endpoints:** `GET /symptoms`, `POST /symptoms`
- **Acceptance Criteria:**
  - Validates optional `reading_id` belongs to patient (`404` otherwise).
  - Escalates low-BP Warning alert (with fainting/confusion/dizziness/weakness or Severe) and HF weight-gain Warning alert (with Severe shortness of breath/chest pain) to `Critical` + Critical routing.
- **AI Prompt:**
  > Read `AGENTS.md` and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 2.4. Implement `BE-018` (`src/modules/symptoms/*`). Write integration tests in `tests/integration/symptoms.test.js` covering low-BP Warning -> Critical escalation and `ConsentGuard: symptoms_and_meals`.

#### `BE-019` — `lifestyle` Module (Meals, Hydration, Activity, Sleep & Fluid Override)
- **Track:** C | **Priority:** P2 | **Depends on:** `BE-003`
- **Files:** `src/modules/lifestyle/lifestyle.{routes,validator,controller,service,repository}.js`, `tests/integration/lifestyle.test.js`
- **Endpoints:** `GET /lifestyle`, `POST /lifestyle/meals`, `POST /lifestyle/activity`
- **Acceptance Criteria:**
  - `GET /lifestyle` computes sleep target (`7–9h`) and hydration target (`2.2` Female / `3.0` Male / `2.6` default, overridden by `follow_up_plans.fluid_limit_liters`).
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Sections 2.6 & 3, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 4. Implement `BE-019` (`src/modules/lifestyle/*`). Write integration tests in `tests/integration/lifestyle.test.js`.

---

### Phase 1 — Track D: Gamification, Rewards, Doctor Workspace, Reports & AI

#### `BE-020` — `rewards` Gamification Engine (`gamification.service.js` & `dailyStreakWorker.js`)
- **Track:** D | **Priority:** P1 | **Depends on:** `BE-003`
- **Files:** `src/modules/rewards/gamification.service.js`, `src/modules/rewards/rewards.repository.js`, `src/jobs/dailyStreakWorker.js`, `tests/unit/gamification.test.js`
- **Acceptance Criteria:**
  - `awardActivity(patientId, points, client)` updates `points`, updates `streak_days` in `users.timezone`, and evaluates `STREAK_7`, `TARGET_MASTER`, `CHECKIN_PRO`, `ACTIVITY_HERO`.
  - `dailyStreakWorker.js` resets `streak_days = 0` when a full patient-local day is missed.
- **AI Prompt:**
  > Read `AGENTS.md` and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 7.1. Implement `BE-020`: `gamification.service.js`, streak/badge SQL in `rewards.repository.js`, and `src/jobs/dailyStreakWorker.js`. Write tests in `tests/unit/gamification.test.js`.

#### `BE-021` — `rewards` Endpoints & Atomic `FOR UPDATE` Voucher Redemption
- **Track:** D | **Priority:** P1 | **Depends on:** `BE-020`
- **Files:** `src/modules/rewards/rewards.{routes,validator,controller,service,repository}.js`, `src/utils/voucherCode.js`, `tests/integration/rewards.test.js`
- **Endpoints:** `GET /rewards`, `POST /rewards/redeem`
- **Acceptance Criteria:**
  - `POST /rewards/redeem` uses `SELECT user_id, points FROM patient_profiles WHERE user_id = $1 FOR UPDATE` inside `withTransaction`.
  - Concurrent `Promise.all` test proves 500 points cannot redeem two 500-point offers (`409 INSUFFICIENT_POINTS`).
- **AI Prompt:**
  > Read `AGENTS.md` (Rule 8) and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 7.2. Implement `BE-021` (`src/modules/rewards/*` + `src/utils/voucherCode.js`). Write integration + `Promise.all` race tests in `tests/integration/rewards.test.js`.

#### `BE-022` — `doctor` Module (Dashboard, Follow-Up Plan & `plan_change_log`)
- **Track:** D | **Priority:** P1 | **Depends on:** `BE-003`, `BE-010`
- **Files:** `src/modules/doctor/doctor.{routes,validator,controller,service,repository}.js`, `tests/integration/doctor.test.js`
- **Endpoints:** `GET /doctor/patients`, `GET /patients/:id/plan`, `PUT /patients/:id/plan`
- **Acceptance Criteria:**
  - `GET /doctor/patients` filters active links, supports `?search=&page=&limit=`, and computes `"Needs attention"` vs `"Stable"`.
  - `PUT /patients/:id/plan` (Doctor + active link only) updates plan, writes before/after diff to `plan_change_log`, and notifies Patient AND all linked Caregivers (`plan_updated`).
- **AI Prompt:**
  > Read `AGENTS.md` (Rules 2 & 3), `02_API_CONTRACT.md` Section 2.8, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 6.2. Implement `BE-022` (`src/modules/doctor/*`). Write integration tests in `tests/integration/doctor.test.js`.

#### `BE-023` — Doctor Medication Add/Edit + Schedule Regeneration + Audit Log
- **Track:** D | **Priority:** P1 | **Depends on:** `BE-015`, `BE-022`
- **Files:** Extend `src/modules/doctor/*` & `src/modules/medications/medications.repository.js`, `tests/integration/doctor.test.js`
- **Endpoints:** `POST /patients/:id/medications`, `PUT /patients/:id/medications/:medId`
- **Acceptance Criteria:**
  - Doctor + active link only (`AND patient_id = $patientId` enforced on `medId`).
  - Regenerates ONLY future `scheduled` logs (`scheduled_at > NOW()`), records `plan_change_log`, and notifies Patient AND all linked Caregivers (`medication_updated`).
- **AI Prompt:**
  > Read `AGENTS.md` (Rules 2 & 3) and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 5.1. Implement `BE-023` inside `doctor` + `medications.repository.js`. Add tests verifying historical `taken` logs are untouched, `plan_change_log` diff is saved, and Patient + Caregiver are notified.

#### `BE-024` — `reports` Module (Analytics, TIR% & Secured PDF/JSON Export)
- **Track:** D | **Priority:** P2 | **Depends on:** `BE-003`
- **Files:** `src/modules/reports/reports.{routes,validator,controller,service,repository}.js`, `src/modules/reports/reportExport.service.js`, `tests/integration/reports.test.js`
- **Endpoints:** `GET /patients/:id/reports`, `POST /patients/:id/reports/export`, `GET /reports/exports/:token`
- **Acceptance Criteria:**
  - `ConsentGuard: reports_and_ai` enforced on ALL 3 endpoints (including export download!).
  - Computes time-series, `average`, `highest`, `lowest`, `tir_percent`, `time_below_70_percent`, `time_below_54_percent`, `adherence_percent`.
- **AI Prompt:**
  > Read `AGENTS.md`, `02_API_CONTRACT.md` Sections 2.8 & 3, and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 6.1. Implement `BE-024` (`src/modules/reports/*`). Write tests in `tests/integration/reports.test.js` verifying TIR math, `Ask first` = 403, and authenticated PDF/JSON export download.

#### `BE-025` — `ai` Module (Non-Diagnostic Assistant, Safety Filter & History)
- **Track:** D | **Priority:** P2 | **Depends on:** `BE-003`
- **Files:** `src/modules/ai/ai.{routes,validator,controller,service,repository}.js`, `src/modules/ai/aiSafety.service.js`, `src/modules/ai/llmProvider.service.js`, `tests/unit/aiSafety.test.js`, `tests/integration/ai.test.js`
- **Endpoints:** `POST /ai/chat`, `GET /ai/history`
- **Acceptance Criteria:**
  - `Patient` ONLY (`403` for Caregiver & Doctor). Rate-limited (`429`).
  - Aggregates 7–30 day context via `ai.repository.js`, filters unsafe diagnostic/dosage responses in `en`/`ar`, persists to `ai_messages`, always returns `disclaimer`.
- **AI Prompt:**
  > Read `AGENTS.md` (Rule 7) and `03_BUSINESS_LOGIC_AND_ENGINES.md` Section 8. Implement `BE-025` (`src/modules/ai/*`). Write unit tests in `tests/unit/aiSafety.test.js` and integration tests in `tests/integration/ai.test.js`.

---

### Phase 2 — Cross-Track Verification & Hardening

| Ticket | Owner | Verification Scope |
|---|---|---|
| `BE-026` | Track A + D | **End-to-End RBAC & ConsentGuard Matrix (`tests/integration/rbacMatrix.test.js`):** tests every role against every endpoint (`Ask first` = `403`, Caregiver write = `403`, Doctor write outside plan/meds = `403`, revoked link = `403`, cross-patient BOLA = `403`/`404`). |
| `BE-027` | Track B + C | **Clinical Safety & Edge Case E2E Suite:** Low-BP Warning -> Symptom `reading_id` Critical escalation; HF 24h/7d weight gain -> Symptom escalation; Asthma null `pef_personal_best` guard; COPD 88–92% no warning; Dismiss alert preservation. |
| `BE-028` | Track C + D | **Cron Idempotency & Concurrency Suite:** Missed-dose double-sweep idempotency, parallel `POST /rewards/redeem` (`FOR UPDATE`), parallel BLE sync deduplication. |

---

### Phase 3 — DevOps & Mobile Integration Handoff

| Ticket | Owner | Scope |
|---|---|---|
| `BE-029` | Track A | `Dockerfile`, `docker-compose.yml` (API + PostgreSQL), GitHub Actions CI running `npm run lint`, `npm run db:migrate`, and `npm test`. |
| `BE-030` | All | Generate Postman / OpenAPI 3.0 collection matching `02_API_CONTRACT.md` and verify every item in Section 12 of `COMPLETE_SYSTEM_WORKFLOW_EN.md` with the Flutter Mobile team. |
