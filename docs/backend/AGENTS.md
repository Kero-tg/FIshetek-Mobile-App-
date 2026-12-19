# AGENTS.md — FiS7etk Backend AI Engineering Instructions

> **Purpose:** Authoritative instruction file for AI coding agents building the **FiS7etk** backend.  
> **Usage:** Place this file at the root of the Backend repository (`AGENTS.md`). Every agent working on any backend ticket MUST read this file plus the relevant sections of `docs/backend/` before writing code.

---

## 1. Identity, Tech Stack & Language Constraints

- **Project:** FiS7etk Backend API & Background Workers (chronic care platform for Patients, Caregivers, and Doctors).
- **Runtime:** Node.js `>=20.11` LTS.
- **Language:** **Plain JavaScript (ESM — `"type": "module"` in `package.json`)**.
  - **DO NOT write TypeScript** (`.ts` files, type annotations, interfaces, enums, or `tsconfig.json`). Use `.js` files with JSDoc comments where helpful.
- **Framework:** Express.js (`express`).
- **Database & SQL Layer:** PostgreSQL 15+ using **`pg` (`node-postgres`)** and numbered SQL migration files (`src/db/migrations/*.sql`).
  - **All SQL queries MUST live inside `*.repository.js` files** using parameterized queries (`$1, $2, ...`) — NEVER concatenate user input into SQL strings.
- **Validation:** `zod` inside `<module>.validator.js` executed via shared `validate()` middleware.
- **Testing:** `vitest` + `supertest` against a real PostgreSQL test database. Never mock away SQL constraints on RBAC, Alert Engine, BLE deduplication, or `FOR UPDATE` transaction tests.

---

## 2. Canonical Reference Files

Before implementing any task, inspect the corresponding specification:
1. `docs/backend/01_DATABASE_SCHEMA.md` — SQL DDL, tables, columns, constraints, indexes, and seed data.
2. `docs/backend/02_API_CONTRACT.md` — Exact endpoints, payloads, responses, HTTP statuses, and error codes.
3. `docs/backend/03_BUSINESS_LOGIC_AND_ENGINES.md` — `ConsentGuard`, Threshold Engine, Escalations, Check-in Bank, Cron Workers, TIR, AI Safety, Rewards.
4. `docs/backend/04_TASKS_AND_TEAM_SPLIT.md` — Ticket definitions, dependencies, exact file ownership, and acceptance criteria.

If there is ever a conflict between memory/assumptions and these specs, **the specs win**.

---

## 3. Non-Negotiable Security, Privacy & Clinical Safety Rules

Violating any rule below is a **blocking defect**. Never bypass or weaken them:

### Rule 1 — Zero Unconsented Data Access (`ConsentGuard`)
- Every Caregiver or Doctor request targeting a patient's data (`GET /vitals`, `GET /checkins`, `GET /medications`, `GET /symptoms`, `GET /lifestyle`, `GET /alerts`, `GET /patients/:id/reports`, `POST /patients/:id/reports/export`, `GET /reports/exports/:token`, `GET /patients/:id/plan`, `PUT /patients/:id/plan`, `POST /patients/:id/medications`, `PUT /patients/:id/medications/:medId`) **MUST** pass through `consentGuard({ category, mode })`.
- A link is valid **ONLY** if `patient_links` has a row matching `(patient_id, linked_user_id)` with `revoked_at IS NULL`.
- For read operations requiring a granular category (`glucose_readings`, `bp_and_weight`, `medication_data`, `symptoms_and_meals`, `reports_and_ai`), the value in `permissions_json[category]` **MUST strictly equal `"Allowed"`**.
- **`"Ask first"` MUST be treated identically to `"Not shared"` → return `403 Forbidden`.**

### Rule 2 — Strict Role Write Boundaries & BOLA/IDOR Prevention
- **Caregiver:** **READ-ONLY forever** on all patient data. A Caregiver may ONLY update their own caregiver profile (`PUT /caregivers/profile`), send link requests (`POST /links/request`), manage their own notifications/preferences/push tokens/auth, and view permitted patient data. Any Caregiver attempt to write patient vitals, meds, plans, symptoms, check-ins, meals, activities, or dismiss alerts MUST return `403 Forbidden`.
- **Doctor:** May write **ONLY** two patient resources when actively linked (`revoked_at IS NULL`):
  1. Follow-up plan (`PUT /patients/:id/plan`)
  2. Patient medications (`POST /patients/:id/medications`, `PUT /patients/:id/medications/:medId`)
  Every other Doctor write on patient data MUST return `403 Forbidden`.
- **Patient:** Cannot call Doctor-only routes (`/doctor/patients`, `PUT /patients/:id/plan`, `POST/PUT /patients/:id/medications`) or Caregiver routes (`/caregiver/patients`) → `403 Forbidden`.
- **Ownership / BOLA Guard:** Every resource query by ID (`medications`, `alerts`, `devices`, `link_requests`, `patient_links`, `vital_readings`) MUST include `AND patient_id = $patientId` (or `AND user_id = $userId`) in the SQL `WHERE` clause so a caller can never access or modify another patient's record by guessing a UUID.

### Rule 3 — Mandatory Audit Log & Notifications on Every Doctor Edit
- Every `PUT /patients/:id/plan`, `POST /patients/:id/medications`, or `PUT /patients/:id/medications/:medId` MUST execute inside `withTransaction(async (client) => ...)` that:
  1. Captures `before` and `after` values and inserts a row into `plan_change_log`.
  2. For medication additions/updates, sets `last_modified_by` & `last_modified_at` and regenerates ONLY future `scheduled` `medication_logs` (`scheduled_at > NOW()`) without overwriting historical `taken`/`missed` logs.
  3. After commit (or via transactional outbox/dispatcher), sends in-app notifications (`notifications` table) + Push Notifications (FCM) to the **Patient** AND **every actively linked Caregiver** (`category = 'plan_updated'` or `'medication_updated'`).

### Rule 4 — Server-Side Thresholds with `NULL` Defaults
- Never trust client-sent status strings (`"Optimal"`, `"Critical"`, etc.) or client-computed thresholds.
- Always load `follow_up_plans` for the patient on the server. For any threshold column that is `NULL` (or if no `follow_up_plans` row exists yet), fall back to the exact medical defaults in `src/config/clinicalDefaults.js` (matching Section 4.1 of `COMPLETE_SYSTEM_WORKFLOW_EN.md`).

### Rule 5 — Alert Dismiss Never Deletes
- `POST /alerts/:id/dismiss` (Patient only) MUST ONLY execute `UPDATE alerts SET patient_acknowledged_at = NOW() WHERE id = $1 AND patient_id = $2`.
- **NEVER delete or soft-hide** dismissed alerts from Caregivers or Doctors. Dismissed alerts remain visible in `GET /alerts`.

### Rule 6 — Mandatory Doctor License Number
- `PUT /doctors/profile` MUST reject missing or blank `license_number` with `422 Validation Error`.

### Rule 7 — Non-Diagnostic AI Safety Guardrail
- `POST /ai/chat` and `GET /ai/history` are **Patient-only** (`403` for Caregiver/Doctor).
- System prompt + post-generation safety filter (`aiSafety.service.js`) MUST strictly forbid diagnosing diseases, prescribing, or suggesting medication/dose changes. It may ONLY explain and summarize the patient's recorded data (7–30 days) and computed patterns.
- Every AI response MUST include the non-diagnostic `disclaimer` field and persist both `user` and `assistant` messages in `ai_messages`.

### Rule 8 — Concurrency & Idempotency Safety
- **Rewards Redemption (`POST /rewards/redeem`):** MUST run inside `withTransaction` using `SELECT user_id, points FROM patient_profiles WHERE user_id = $1 FOR UPDATE` before checking points, deducting balance, and inserting the unique voucher.
- **BLE Device Sync (`POST /devices/:id/sync`):** Deduplicate readings using `INSERT INTO vital_readings (...) VALUES (...) ON CONFLICT (device_id, recorded_at) WHERE device_id IS NOT NULL DO NOTHING RETURNING *` so duplicate syncs do not duplicate alerts or points.
- **Daily Check-in (`POST /checkins`):** Enforce at most one check-in per patient per local calendar day (`UNIQUE (patient_id, checkin_date)` → `409 DUPLICATE_CHECKIN`).
- **Medication Dose Log (`POST /medications/:id/log`):** Only award `+10` points when a log transitions to `'taken'` for the first time (never double-award on repeated clicks).
- **Cron Workers:** Must be idempotent (atomic `UPDATE ... WHERE status = 'scheduled' RETURNING ...` before sending missed-dose alerts).

### Rule 9 — Unified API Envelopes
- **Errors:** ALL errors MUST return:
  ```json
  {
    "error": {
      "code": "ERROR_CODE",
      "message": "Human-readable error message",
      "details": []
    }
  }
  ```
- **Pagination:** ALL list endpoints (`GET /vitals`, `GET /alerts`, `GET /notifications`, `GET /symptoms`, `GET /doctor/patients`, `GET /checkins`, `GET /ai/history`) MUST support `?page=1&limit=20` (clamped `1 <= limit <= 100`) and return:
  ```json
  {
    "data": [],
    "meta": { "page": 1, "limit": 20, "total": 0, "has_next": false }
  }
  ```

### Rule 10 — PHI / PII Protection in Logs & Responses
- Never log `password`, `password_hash`, JWT tokens, `refresh_token`, raw Google `id_token`, or raw patient clinical payloads in info logs.
- Never return `password_hash` in any API response.
- Never leak another patient's existence or clinical values inside `403` / `404` error messages.

---

## 4. Strict 5-Layer Module Architecture

Every module under `src/modules/<module>/` MUST follow this exact dependency direction (top -> down only):

```text
<module>.routes.js
   │  Wires Express router + middleware (authGuard, roleGuard, consentGuard, validate(<module>.validator.js))
   ▼
<module>.controller.js
   │  Extracts req.user, req.validated.{params,query,body}, calls service, sends HTTP status + JSON
   ▼
<module>.service.js
   │  Pure business logic, transactions (withTransaction), calls shared engines & own/other services
   ▼
<module>.repository.js
      ALL SQL queries using pg Pool or transaction client ($1, $2 parameterized SQL ONLY)
```

### Strict Layer Boundaries (Never Mix!)
1. **Routes (`*.routes.js`)**: No business logic, no SQL, no `try/catch` (wrap handlers with `asyncHandler`).
2. **Middleware & Validators (`src/middleware/*` & `*.validator.js`)**: Zod schemas validate all `params`, `query`, and `body`. Unknown fields stripped or validated cleanly. `req.validated` holds parsed values.
3. **Controllers (`*.controller.js`)**: Never import `pool` or write SQL. Never contain `if (glucose < 54)` business logic.
4. **Services (`*.service.js`)**: Never import `req` or `res` (Express HTTP objects) and NEVER write raw SQL strings directly! Call `*.repository.js` methods (passing optional `client = pool` for transactions).
5. **Repositories (`*.repository.js`)**: Contain **ONLY SQL queries and row mapping** (`pool.query(sql, params)` or `client.query(sql, params)`). Never contain HTTP logic, business threshold decisions, or FCM/SMS side effects.
   - Always pass `(params, client = pool)` as the repository signature so any repository method seamlessly participates in `withTransaction(async (client) => ...)`!

### Naming Conventions
- **Database tables & columns & JSON API keys:** `snake_case` (e.g., `patient_profiles`, `share_code`, `value_primary`).
- **JavaScript files, functions, variables:** `camelCase` (e.g., `vitals.repository.js`, `insertVitalReading`).
- **Constants & error codes:** `UPPER_SNAKE_CASE` (e.g., `CONSENT_DENIED`, `INSUFFICIENT_POINTS`).

### Shared Engines (Do Not Duplicate Logic!)
- Alert evaluation (`POST /vitals`, `POST /devices/:id/sync`, `POST /symptoms`, `POST /checkins`) -> `src/modules/alerts/alertEngine.service.js`
- Points, daily streak, and badge checks -> `src/modules/rewards/gamification.service.js`
- In-app notifications + FCM push + SMS + Email -> `src/modules/notifications/dispatcher.service.js`

---

## 5. Standard Error Codes & PostgreSQL Error Mapping

| HTTP Status | `error.code` | Trigger / PostgreSQL Error |
|---|---|---|
| `400` | `BAD_REQUEST` | Malformed JSON, invalid role transition, PG `22P02` invalid UUID syntax |
| `401` | `UNAUTHORIZED` | Missing/invalid/expired JWT, bad login credentials, revoked/expired refresh token |
| `403` | `FORBIDDEN` / `CONSENT_DENIED` | Role mismatch, unlinked patient, revoked link, permission `'Not shared'` or `'Ask first'`, Caregiver write, unauthorized Doctor write |
| `404` | `NOT_FOUND` / `INVALID_SHARE_CODE` | Resource not found (or owned by another patient), or `POST /links/request` with non-existent `share_code` |
| `409` | `CONFLICT` / `EMAIL_EXISTS` / `INSUFFICIENT_POINTS` / `DUPLICATE_CHECKIN` / `ALREADY_LINKED` | PG `23505` unique violation, insufficient reward points, duplicate daily check-in, already linked/pending |
| `422` | `VALIDATION_ERROR` | Zod failure, out-of-range clinical vitals, missing Doctor `license_number`, PG `23514` check constraint violation |
| `429` | `RATE_LIMIT_EXCEEDED` | Exceeded `/ai/chat` or `/auth/*` rate limits |
| `500` | `INTERNAL_ERROR` | Unhandled server errors (never expose stack trace or SQL strings in `NODE_ENV=production`) |

---

## 6. Agent Execution Protocol (Per Ticket)

When assigned a ticket from `docs/backend/04_TASKS_AND_TEAM_SPLIT.md`:
1. **Read First:** Read the ticket spec, dependencies, and referenced sections of `01_DATABASE_SCHEMA.md`, `02_API_CONTRACT.md`, and `03_BUSINESS_LOGIC_AND_ENGINES.md`.
2. **Check Existing Code:** Inspect `src/config/clinicalDefaults.js`, `src/db/transaction.js`, `src/middleware/*`, and existing repositories before adding helpers.
3. **Follow the 5 Layers:** Write `<module>.validator.js`, `<module>.repository.js` (parameterized SQL), `<module>.service.js`, `<module>.controller.js`, `<module>.routes.js`, and mount in `src/routes.js`.
4. **Write Automated Tests:** Every ticket MUST include Vitest + Supertest tests covering:
   - Happy path(s)
   - Validation errors (`422`) and invalid UUIDs (`400`)
   - Role, BOLA/ownership, & `ConsentGuard` negative tests (`403` for Caregiver write, `Ask first` = `403`, revoked link = `403`, unlinked Doctor = `403`)
   - Ticket-specific edge cases (low-BP escalation, BLE deduplication, `FOR UPDATE` concurrency, check-in deduplication, alert dismiss preservation).
5. **Verify Before Done:** Run lint and tests locally before reporting completion:
   ```bash
   npm run lint
   npm test
   ```
   Never claim tests pass unless you ran them after your final edit and observed all tests passing without skipped assertions.
6. **Do Not Scope-Creep:** Only touch files assigned to your ticket/track unless coordinating an explicit shared interface change.
