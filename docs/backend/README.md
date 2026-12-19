# FiS7etk Backend Documentation & AI Engineering Hub

> **Target Stack:** Node.js (v20+ LTS) · JavaScript (ESM) · Express.js · PostgreSQL 15+ (`pg` node-postgres + SQL Migrations + Repository Pattern) · Zod · Vitest + Supertest  
> **Source of Truth:** Derived from [COMPLETE_SYSTEM_WORKFLOW_EN.md](../../COMPLETE_SYSTEM_WORKFLOW_EN.md) and aligned with the Flutter mobile models in this repository.

---

## 1. Documentation Map

| Document | Purpose | Primary Audience |
|---|---|---|
| **[AGENTS.md](./AGENTS.md)** | **Strict rules, 5-layer module pattern (`routes -> validator -> controller -> service -> repository`), clinical/security invariants, SQL guidelines, and AI execution protocol** | AI Coding Agents (copy to Backend repo root as `AGENTS.md`) |
| **[01_DATABASE_SCHEMA.md](./01_DATABASE_SCHEMA.md)** | Complete PostgreSQL DDL (`src/db/migrations/`), 26 tables, 14 enums, constraints, partial indexes, `FOR UPDATE` locking, and seed data | All Backend Devs & AI Agents |
| **[02_API_CONTRACT.md](./02_API_CONTRACT.md)** | All 45 core endpoints + supporting endpoints, JSON request/response schemas, unified error/pagination envelopes, clinical ranges, and Flutter field mappings | Backend Devs, Mobile Devs & QA |
| **[03_BUSINESS_LOGIC_AND_ENGINES.md](./03_BUSINESS_LOGIC_AND_ENGINES.md)** | Deep specs for `ConsentGuard`, Clinical Threshold & Alert Engine, Check-in Bank, Cron Workers, TIR/Reports, Gamification & AI Safety | Backend Devs & AI Agents |
| **[04_TASKS_AND_TEAM_SPLIT.md](./04_TASKS_AND_TEAM_SPLIT.md)** | Multi-developer parallel track split (4 tracks, 30 tickets `BE-001`–`BE-030`), dependency graph, exact module file ownership, and per-ticket AI prompts | Backend Team Lead, Devs & AI Agents |

---

## 2. Backend Tech Stack (Node.js + JavaScript + PostgreSQL)

| Layer | Choice | Rationale |
|---|---|---|
| **Runtime & Language** | Node.js `>=20.11` LTS, **JavaScript (ESM `"type": "module"`)** | Zero compile step, native ES modules, matches team stack |
| **Web Framework** | `express` (`^4.21`) + `helmet` + `cors` + `express-rate-limit` | Clean middleware pipeline for `authGuard`, `roleGuard`, `consentGuard`, `validate`, `errorHandler` |
| **PostgreSQL & SQL Layer** | `pg` (`node-postgres` Pool) + numbered `.sql` migrations (`src/db/migrate.js`) | Explicit parameterized SQL (`$1, $2`) inside `*.repository.js`, full control over `FOR UPDATE`, `ON CONFLICT DO NOTHING`, partial indexes, and `UPDATE ... RETURNING` |
| **Validation** | `zod` | Strict runtime schema validation for body/query/params mapped to `VALIDATION_ERROR` |
| **Authentication** | `jsonwebtoken` + `bcryptjs` + `google-auth-library` | Short-lived JWT Access Tokens (`15m`), DB-backed rotated Refresh Tokens (`30d`), Google ID Token verification |
| **Background Jobs** | `node-cron` + atomic PostgreSQL state transitions | 15-minute missed-dose worker, daily schedule generator, hourly timezone streak checker |
| **Push, SMS & Email** | `firebase-admin` (FCM) + pluggable SMS (`twilio`/mock) & Email adapters | Instant clinical critical alerts, Caregiver SMS, and password reset OTP delivery |
| **AI Summarizer** | Pluggable LLM provider (`@google/genai` or `openai`) | Strict non-diagnostic summarization of 7–30 day recorded data with deterministic safety filter |
| **PDF Reports** | `pdfkit` | Server-side PDF export for `/patients/:id/reports/export` |
| **Logging & Testing** | `pino` (with PHI redaction) + **Vitest** + **Supertest** + **ESLint 9** (`eslint.config.js`) | Fast ESM-native unit & HTTP integration tests against a dedicated PostgreSQL test database |

---

## 3. Complete Modular Repository & File Structure

Every domain feature lives under `src/modules/<module>/` and strictly separates **Routes**, **Middleware/Validators**, **Controllers**, **Services**, and **Repositories (SQL Queries)**:

```text
fis7etk-backend/
├── AGENTS.md                                      # Copied from docs/backend/AGENTS.md
├── package.json                                   # "type": "module", scripts: dev, start, test, lint, db:migrate, db:seed
├── eslint.config.js                               # ESLint 9 flat config for Node.js ESM
├── vitest.config.js                               # Vitest configuration for unit & integration tests
├── .env.example                                   # Required environment variables (no real secrets)
├── Dockerfile                                     # Production container
├── docker-compose.yml                             # Local API + PostgreSQL 15+ stack
├── storage/
│   └── exports/                                   # Temporary generated PDF/JSON exports (gitignored)
└── src/
    ├── app.js                                     # Express app setup (helmet, cors, json, routes, 404, errorHandler) — NO .listen()
    ├── server.js                                  # Bootstraps DB check, app.listen(), cron workers, graceful SIGTERM/SIGINT shutdown
    ├── routes.js                                  # Aggregates and mounts all module routers under /api/v1
    ├── config/
    │   ├── env.js                                 # Zod-validated environment configuration
    │   └── clinicalDefaults.js                    # Section 4.1 default medical thresholds & Section 6.2 lifestyle targets
    ├── constants/
    │   ├── enums.js                               # Roles, conditions, permission keys, severities, vital types
    │   ├── errorCodes.js                          # Standardized error codes & HTTP statuses
    │   └── checkinQuestions.js                    # Shared 11-question bank constants & condition mapping
    ├── db/
    │   ├── pool.js                                # pg.Pool singleton + query helper
    │   ├── transaction.js                         # withTransaction(async (client) => ...) BEGIN/COMMIT/ROLLBACK wrapper
    │   ├── migrate.js                             # Runs ordered SQL migrations tracked in schema_migrations
    │   ├── seed.js                                # Seeds checkin_questions (en/ar), badges, reward_offers
    │   └── migrations/
    │       ├── 001_enums_and_auth.sql             # Enums, users, refresh_tokens, password_reset_tokens, push_tokens
    │       ├── 002_profiles_and_consent.sql       # patient/caregiver/doctor profiles, conditions, link_requests, patient_links
    │       ├── 003_plans_vitals_devices.sql       # follow_up_plans, plan_change_log, connected_devices, vital_readings
    │       ├── 004_meds_checkins_lifestyle.sql    # medications, medication_logs, checkin_questions, daily_checkins, symptoms, meals, activity
    │       ├── 005_alerts_notifs_ai_rewards.sql   # alerts, notifications, report_exports, ai_messages, badges, rewards
    │       └── 006_indexes.sql                    # Partial unique indexes & performance indexes
    ├── middleware/
    │   ├── authGuard.js                           # Verifies Bearer JWT -> sets req.user { id, role, language, timezone }
    │   ├── roleGuard.js                           # Restricts route to allowed roles
    │   ├── consentGuard.js                        # Enforces patient_links, permissions_json ('Ask first' = 403), write rules
    │   ├── validate.js                            # Runs Zod schemas on params, query, body -> 422 VALIDATION_ERROR
    │   ├── rateLimiter.js                         # Auth & /ai/chat rate limiting (429)
    │   ├── requestLogger.js                       # Pino HTTP logger with PHI/secret redaction
    │   └── errorHandler.js                        # Converts AppError, ZodError, and PostgreSQL codes (23505, 23503, 23514) to unified error JSON
    ├── utils/
    │   ├── appError.js                            # AppError(statusCode, code, message, details)
    │   ├── asyncHandler.js                        # Wraps async Express handlers and forwards errors to next(err)
    │   ├── pagination.js                          # Parses ?page=1&limit=20 (max 100) and builds { data, meta }
    │   ├── shareCode.js                           # Generates 6-digit numeric share_code & invite link
    │   ├── voucherCode.js                         # Generates unique FSK-XXXX-XXXX voucher codes
    │   └── timezone.js                            # Patient-timezone local calendar date & UTC schedule timestamp helpers
    ├── jobs/
    │   ├── index.js                               # Registers cron schedules and stop handlers
    │   ├── missedDoseWorker.js                    # Every 15 min (*/15 * * * *): marks missed doses > 60 min & notifies
    │   ├── dailyScheduleWorker.js                 # Hourly check at local 00:05: generates daily medication_logs
    │   └── dailyStreakWorker.js                   # Hourly check: resets streak_days = 0 if a full local day was missed
    └── modules/
        ├── auth/
        │   ├── auth.routes.js                     # /auth/* routes
        │   ├── auth.validator.js                  # Zod schemas for register, login, google, refresh, reset-password
        │   ├── auth.controller.js
        │   ├── auth.service.js
        │   └── auth.repository.js                 # SQL queries for users, refresh_tokens, password_reset_tokens
        ├── users/
        │   ├── users.routes.js                    # /users/role, /users/preferences, /users/push-token
        │   ├── users.validator.js
        │   ├── users.controller.js
        │   ├── users.service.js
        │   └── users.repository.js                # SQL queries for user role, language, timezone, push_tokens
        ├── profiles/
        │   ├── profiles.routes.js                 # /patients/profile, /patients/conditions, /caregivers/profile, /doctors/profile
        │   ├── profiles.validator.js
        │   ├── profiles.controller.js
        │   ├── profiles.service.js
        │   └── profiles.repository.js             # SQL queries for patient_profiles, patient_conditions, caregiver_profiles, doctor_profiles
        ├── links/
        │   ├── links.routes.js                    # /links/*, /sharing/permissions, /caregiver/patients
        │   ├── links.validator.js
        │   ├── links.controller.js
        │   ├── links.service.js
        │   └── links.repository.js                # SQL queries for link_requests & patient_links
        ├── vitals/
        │   ├── vitals.routes.js                   # GET /vitals, POST /vitals
        │   ├── vitals.validator.js                # Clinical bounds per vital_type
        │   ├── vitals.controller.js
        │   ├── vitals.service.js
        │   └── vitals.repository.js               # SQL queries for vital_readings + 24h/7d weight lookbacks
        ├── devices/
        │   ├── devices.routes.js                  # GET/POST /devices, POST /devices/:id/sync
        │   ├── devices.validator.js
        │   ├── devices.controller.js
        │   ├── devices.service.js
        │   └── devices.repository.js              # SQL queries for connected_devices + ON CONFLICT (device_id, recorded_at) sync
        ├── medications/
        │   ├── medications.routes.js              # GET/POST/DELETE /medications, POST /medications/:id/log
        │   ├── medications.validator.js
        │   ├── medications.controller.js
        │   ├── medications.service.js
        │   └── medications.repository.js          # SQL queries for medications & medication_logs + adherence math
        ├── checkins/
        │   ├── checkins.routes.js                 # GET /checkins/questions, GET/POST /checkins
        │   ├── checkins.validator.js
        │   ├── checkins.controller.js
        │   ├── checkins.service.js
        │   └── checkins.repository.js             # SQL queries for checkin_questions (dedup + lang) & daily_checkins
        ├── symptoms/
        │   ├── symptoms.routes.js                 # GET/POST /symptoms
        │   ├── symptoms.validator.js
        │   ├── symptoms.controller.js
        │   ├── symptoms.service.js
        │   └── symptoms.repository.js             # SQL queries for symptom_logs + reading_id lookup
        ├── lifestyle/
        │   ├── lifestyle.routes.js                # GET /lifestyle, POST /lifestyle/meals, POST /lifestyle/activity
        │   ├── lifestyle.validator.js
        │   ├── lifestyle.controller.js
        │   ├── lifestyle.service.js
        │   └── lifestyle.repository.js            # SQL queries for meal_logs & activity_logs
        ├── alerts/
        │   ├── alerts.routes.js                   # GET /alerts, POST /alerts/:id/dismiss
        │   ├── alerts.validator.js
        │   ├── alerts.controller.js
        │   ├── alerts.service.js
        │   ├── alertEngine.service.js             # Pure + orchestrated threshold evaluator & escalation engine
        │   └── alerts.repository.js               # SQL queries for alerts & follow_up_plans threshold loading
        ├── notifications/
        │   ├── notifications.routes.js            # GET /notifications, POST /notifications/read-all
        │   ├── notifications.validator.js
        │   ├── notifications.controller.js
        │   ├── notifications.service.js
        │   ├── dispatcher.service.js              # Fan-out service: DB notifications + FCM Push + SMS + Email adapters
        │   └── notifications.repository.js        # SQL queries for notifications & recipient push tokens/phones
        ├── reports/
        │   ├── reports.routes.js                  # GET /patients/:id/reports, POST /patients/:id/reports/export, GET /reports/exports/:token
        │   ├── reports.validator.js
        │   ├── reports.controller.js
        │   ├── reports.service.js
        │   ├── reportExport.service.js            # PDFKit / JSON export generator
        │   └── reports.repository.js              # SQL aggregations for time series, min/max/avg, TIR%, adherence% & report_exports
        ├── doctor/
        │   ├── doctor.routes.js                   # GET /doctor/patients, GET/PUT /patients/:id/plan, POST/PUT /patients/:id/medications*
        │   ├── doctor.validator.js
        │   ├── doctor.controller.js
        │   ├── doctor.service.js
        │   └── doctor.repository.js               # SQL queries for doctor patient list, follow_up_plans, plan_change_log
        ├── ai/
        │   ├── ai.routes.js                       # POST /ai/chat, GET /ai/history
        │   ├── ai.validator.js
        │   ├── ai.controller.js
        │   ├── ai.service.js
        │   ├── aiSafety.service.js                # Strict system prompt builder & post-LLM diagnostic/dosage safety filter
        │   ├── llmProvider.service.js             # Pluggable Gemini / OpenAI adapter
        │   └── ai.repository.js                   # SQL queries for 7-30 day patient context & ai_messages
        └── rewards/
            ├── rewards.routes.js                  # GET /rewards, POST /rewards/redeem
            ├── rewards.validator.js
            ├── rewards.controller.js
            ├── rewards.service.js
            ├── gamification.service.js            # Points, timezone-safe streaks, badge criteria checks
            └── rewards.repository.js              # SQL queries including SELECT ... FOR UPDATE redemption transaction
```

Tests directory structure:
```text
tests/
├── helpers/
│   ├── testDb.js                                  # Truncate/reset PostgreSQL test DB + run seed
│   └── fixtures.js                                # Create Patient, Caregiver, Doctor, tokens, active/revoked/Ask-first links
├── unit/
│   ├── consentGuard.test.js
│   ├── alertEngine.test.js
│   ├── checkinQuestions.test.js
│   ├── aiSafety.test.js
│   └── gamification.test.js
└── integration/
    ├── auth.test.js
    ├── profiles.test.js
    ├── links.test.js
    ├── vitals.test.js
    ├── devices.test.js
    ├── medications.test.js
    ├── checkins.test.js
    ├── symptoms.test.js
    ├── lifestyle.test.js
    ├── alerts.test.js
    ├── notifications.test.js
    ├── doctor.test.js
    ├── reports.test.js
    ├── ai.test.js
    ├── rewards.test.js
    ├── cronWorkers.test.js
    └── rbacMatrix.test.js
```

---

## 4. Mobile Repo Branches Note (`KirolsGeorge/design` vs `main`)

During repository inspection, two Flutter structures were observed across branches:
- Current working branch (`KirolsGeorge/design`) has flat files under `lib/` (`lib/app_state.dart`, `lib/screens.dart`, etc.).
- `origin/main` has the refactored **Phase 2 (`Enhanced 2`)** modular layout referenced in `COMPLETE_SYSTEM_WORKFLOW_EN.md` (`lib/data/app_state.dart`, `lib/caregiver/models/models.dart`, `lib/routes/app_routes.dart`, `docs/Group_E_Phase2_Documentation.md`).

All field mappings in [02_API_CONTRACT.md](./02_API_CONTRACT.md) explicitly document the `origin/main` Flutter models and UI labels so the Mobile team can wire HTTP calls cleanly once branches are synchronized.
