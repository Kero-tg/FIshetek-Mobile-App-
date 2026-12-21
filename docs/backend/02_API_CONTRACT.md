# 02 — Complete REST API Contract & Mobile Mapping

> **Base URL:** `/api/v1`  
> **Content-Type:** `application/json; charset=utf-8`  
> **Authentication:** `Authorization: Bearer <access_token>` (JWT)  
> **JSON Field Naming:** `snake_case` everywhere.

---

## 1. Unified Envelopes & Standards

### 1.1 Unified Error Response
Every error (`400`, `401`, `403`, `404`, `409`, `422`, `429`, `500`) MUST return:
```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Human-readable error message",
    "details": [
      { "field": "value_primary", "issue": "Must be between 20 and 800 mg/dL" }
    ]
  }
}
```
When there are no field-level details, return `"details": []`.

### 1.2 Pagination Standard
All list endpoints support `?page=1&limit=20` (`page >= 1`, `1 <= limit <= 100`, default `limit = 20`) and return:
```json
{
  "data": [],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 145,
    "has_next": true
  }
}
```

---

## 2. Core Contract Endpoints (Canonical Specification)

### 2.1 Auth & User Role

#### `POST /auth/register` (Public)
- **Body:** `{ "full_name": "Ahmed Ali", "email": "ahmed@example.com", "password": "StrongPassword123" }` (`password` min 8 chars)
- **201 Response:**
  ```json
  {
    "user": { "id": "uuid", "full_name": "Ahmed Ali", "email": "ahmed@example.com", "role": null, "language": "en", "timezone": "Africa/Cairo" },
    "access_token": "jwt...",
    "refresh_token": "opaque..."
  }
  ```
- **Errors:** `400`, `409` (`EMAIL_EXISTS`), `422`

#### `POST /auth/login` (Public)
- **Body:** `{ "email": "ahmed@example.com", "password": "StrongPassword123" }`
- **Behavior:** Verifies password, generates hashed 6-digit OTP in `login_otps` (10-min TTL, invalidating prior pending codes), and dispatches via email adapter (`nodemailer` SMTP).
- **200 Response:** `{ "otp_required": true, "email": "ahmed@example.com", "expires_in_seconds": 600, "message": "Verification code sent to your email." }`
- **Errors:** `401` (`UNAUTHORIZED`), `422`, `502` (SMTP delivery error)

#### `POST /auth/login/verify-otp` (Public)
- **Body:** `{ "email": "ahmed@example.com", "code": "123456" }`
- **Behavior:** Validates unused non-expired 6-digit code in `login_otps` inside a transaction (`FOR UPDATE`), marks `used_at = NOW()`, and issues access + refresh tokens.
- **200 Response:** `{ "user": {...}, "access_token": "...", "refresh_token": "..." }`
- **Errors:** `401` (`UNAUTHORIZED`), `422`

#### `POST /auth/google` (Public)
- **Body:** `{ "id_token": "google-id-token" }`
- **Behavior:** Verifies Google ID Token via `google-auth-library`. Creates user if new (or links by verified email/`google_id`).
- **200 Response:** `{ "user": {...}, "access_token": "...", "refresh_token": "..." }`
- **Errors:** `401` (`INVALID_GOOGLE_TOKEN`), `422`

#### `POST /auth/refresh` (Public)
- **Body:** `{ "refresh_token": "..." }`
- **Behavior:** Validates active non-revoked token in `refresh_tokens`, atomically revokes old token (rotation), issues new pair.
- **200 Response:** `{ "access_token": "...", "refresh_token": "..." }`
- **Errors:** `401` (`TOKEN_REVOKED` / `TOKEN_EXPIRED`), `422`

#### `POST /auth/logout` (Any Auth)
- **Body:** `{ "refresh_token": "..." }`
- **200 Response:** `{ "success": true }`
- **Errors:** `401`

#### `POST /auth/forgot-password` (Public)
- **Body:** `{ "email": "ahmed@example.com" }`
- **Behavior:** Creates hashed 6-digit OTP in `password_reset_tokens` (15-min TTL) and dispatches via email adapter. (Note: return `404` if email not found per Section 11 table, or configurable).
- **200 Response:** `{ "message": "Password reset code sent." }`
- **Errors:** `404`, `422`

#### `GET /auth/me` (Any Auth)
- **200 Response:**
  ```json
  {
    "user": { "id": "uuid", "full_name": "Ahmed", "email": "ahmed@fis7etk.app", "phone": null, "language": "en", "timezone": "Africa/Cairo" },
    "role": "Patient",
    "profile_complete": true,
    "conditions_complete": true,
    "conditions": ["Diabetes"],
    "diabetes_type": "Type 2",
    "share_code": "482915",
    "invite_link": "fis7etk://link?code=482915",
    "unread_count": 3
  }
  ```
  - `profile_complete` is `true` when the user's role profile row (`patient_profiles`, `caregiver_profiles`, or `doctor_profiles`) exists.
- **Errors:** `401`

#### `POST /users/role` (Any Auth)
- **Body:** `{ "role": "Patient" | "Caregiver" | "Doctor" }`
- **Behavior:** Sets `users.role`. Rejects switching roles with `409` once a role profile already exists.
- **200 Response:** `{ "role": "Patient" }`
- **Errors:** `400`, `401`, `409`, `422`

---

### 2.2 Role Profiles & Conditions

#### `PUT /patients/profile` (Patient Only)
- **Body:**
  ```json
  {
    "full_name": "Ahmed Ali",
    "dob": "1990-05-14",
    "gender": "Male",
    "height_cm": 175,
    "weight_kg": 76,
    "emergency_contact": "+201001234567",
    "pef_personal_best": 480
  }
  ```
  (`emergency_contact`, `gender`, `pef_personal_best` optional)
- **Behavior:** Upserts `patient_profiles`, updates `users.full_name`, generates unique 6-digit `share_code` on first creation.
- **200 Response:** `{ "profile": { ... }, "share_code": "482915", "invite_link": "fis7etk://link?code=482915" }`
- **Errors:** `401`, `403`, `422`

#### `PUT /patients/conditions` (Patient Only)
- **Body:**
  ```json
  {
    "conditions": ["Diabetes", "Hypertension"],
    "diabetes_type": "Type 2"
  }
  ```
  - Allowed `conditions` (min 1): `"Diabetes"`, `"Hypertension"`, `"Asthma"`, `"HeartFailure"`, `"COPD"`.
  - Allowed `diabetes_type`: `"Type 1"`, `"Type 2"`, or `null`.
- **200 Response:** `{ "conditions": ["Diabetes", "Hypertension"], "diabetes_type": "Type 2" }`
- **Errors:** `401`, `403`, `422`

#### `PUT /caregivers/profile` (Caregiver Only)
- **Body:** `{ "full_name": "Mona Ali", "phone": "+201009998887", "relationship": "Sister" }`
- **200 Response:** `{ "profile": { "user_id": "uuid", "full_name": "Mona Ali", "phone": "+201009998887", "relationship": "Sister" } }`
- **Errors:** `401`, `403`, `422`

#### `PUT /doctors/profile` (Doctor Only)
- **Body:** `{ "full_name": "Dr. Sara Mahmoud", "phone": "+201011122233", "specialty_clinic": "Endocrinology", "license_number": "EGY-MED-88421" }`
- **Validation:** `license_number` is **strictly required** (non-empty trimmed string).
- **200 Response:** `{ "profile": { "user_id": "uuid", "full_name": "...", "phone": "...", "specialty_clinic": "...", "license_number": "..." } }`
- **Errors:** `401`, `403`, `422` (`license_number` missing/blank)

---

### 2.3 Linking & Consent Permissions

#### `POST /links/request` (Caregiver or Doctor)
- **Body:** `{ "code": "482915" }` (6-digit `share_code`)
- **Behavior:**
  - Code not found -> `404` `{ error: { code: "INVALID_SHARE_CODE", message: "No patient found for this share code", details: [] } }`.
  - Active link exists (`revoked_at IS NULL`) -> `409 ALREADY_LINKED`.
  - Pending request already exists -> `409 CONFLICT`.
  - Otherwise creates `link_requests` (`status = 'pending'`) + notifies Patient (in-app + FCM). (Note: retrying after a `declined` or `revoked` link is allowed.)
- **201 Response:** `{ "status": "sent", "request_id": "uuid" }`
- **Errors:** `401`, `403`, `404`, `409`, `422`

#### `GET /links/requests` (Patient Only)
- **200 Response:** `{ "data": [{ "id": "uuid", "requester_id": "uuid", "requester_name": "Mona Ali", "requester_role": "Caregiver", "status": "pending", "created_at": "..." }] }`
- **Errors:** `401`, `403`

#### `POST /links/requests/{id}/respond` (Patient Only)
- **Body:** `{ "approve": true }` (`true | false`)
- **Behavior:**
  - Verifies request belongs to authenticated patient (`AND patient_id = req.user.id`) and is `pending`.
  - `approve: true` -> transactionally updates `link_requests.status = 'approved'`, creates `patient_links` with default permissions (`reports_and_ai: "Ask first"`, other 4 `"Allowed"`), notifies requester (`category: 'link_response'`).
  - `approve: false` -> updates `link_requests.status = 'declined'`, notifies requester (`category: 'link_response'`).
- **200 Response:** `{ "status": "approved" | "declined", "link_id": "uuid-or-null" }`
- **Errors:** `401`, `403`, `404`, `409` (already responded), `422`

#### `GET /sharing/permissions` (Patient Only)
- **200 Response:**
  ```json
  {
    "share_code": "482915",
    "invite_link": "fis7etk://link?code=482915",
    "emergency_alerts_auto_share": true,
    "permissions": {
      "glucose_readings": "Allowed",
      "bp_and_weight": "Allowed",
      "medication_data": "Allowed",
      "symptoms_and_meals": "Allowed",
      "reports_and_ai": "Ask first"
    },
    "linked_users": [
      { "link_id": "uuid", "user_id": "uuid", "full_name": "Mona Ali", "role": "Caregiver", "permissions": {...}, "created_at": "..." }
    ]
  }
  ```
- **Errors:** `401`, `403`

#### `PATCH /sharing/permissions` (Patient Only)
- **Body:**
  ```json
  {
    "link_id": "optional-uuid-to-target-specific-link",
    "emergency_alerts_auto_share": true,
    "permissions": {
      "reports_and_ai": "Allowed"
    }
  }
  ```
  (If `link_id` is omitted, updates `permissions_json` across all active links for that patient; if `link_id` is provided, verifies ownership `AND patient_id = req.user.id` and updates that link.)
- **200 Response:** `{ "permissions": { ... }, "emergency_alerts_auto_share": true }`
- **Errors:** `401`, `403`, `404`, `422`

#### `DELETE /links/{linkId}` (Patient Only)
- **Behavior:** Sets `revoked_at = NOW()` on `patient_links` where `id = linkId AND patient_id = req.user.id AND revoked_at IS NULL`.
- **200 Response:** `{ "revoked": true }`
- **Errors:** `401`, `403`, `404`

---

### 2.4 Vitals & Connected Devices

#### `GET /vitals` (Patient, Linked Caregiver/Doctor via `ConsentGuard`)
- **Query:** `?patient_id=<uuid>&type=glucose|bp|weight|spo2|pef|pulse|resp_rate&page=1&limit=20`
  - If caller is `Patient`, `patient_id` defaults to `req.user.id` (`403` if passing another patient's ID).
  - If caller is `Caregiver` or `Doctor`, `patient_id` is **required** (`422` if missing).
  - **ConsentGuard Rules:**
    - `type=glucose` -> requires `permissions_json.glucose_readings === "Allowed"`.
    - `type=bp` or `type=weight` -> requires `permissions_json.bp_and_weight === "Allowed"`.
    - `type=spo2|pef|pulse|resp_rate` -> requires active `patient_links` (`revoked_at IS NULL`) and `permissions_json.bp_and_weight === "Allowed"` (or if omitted `type`, SQL automatically filters out `glucose` unless `glucose_readings === "Allowed"` and filters out `bp`/`weight`/`spo2`/`pef`/`pulse`/`resp_rate` unless `bp_and_weight === "Allowed"`; if neither category is `"Allowed"`, return `403 CONSENT_DENIED`).
- **200 Response:** Paginated `{ "data": [VitalReading], "meta": {...} }`
- **Errors:** `401`, `403`, `422`

#### `POST /vitals` (Patient Only)
- **Body:**
  ```json
  {
    "vital_type": "glucose",
    "value_primary": 104,
    "value_secondary": null,
    "tag": "Fasting",
    "note": "Before breakfast",
    "source": "manual",
    "recorded_at": "2026-12-20T06:30:00Z"
  }
  ```
- **Clinical Validation Ranges (`422` if violated):**
  - `glucose`: `20` to `800` mg/dL
  - `bp`: `value_primary` (systolic) `40` to `300` mmHg; `value_secondary` (diastolic, **required**) `25` to `200` mmHg; `value_primary > value_secondary`
  - `weight`: `10` to `400` kg (also updates `patient_profiles.weight_kg` when this is the patient's latest weight reading)
  - `spo2`: `40` to `100` %
  - `pef`: `50` to `900` L/min
  - `pulse`: `25` to `250` bpm
  - `resp_rate`: `4` to `60` breaths/min
- **201 Response:**
  ```json
  {
    "reading": { "id": "uuid", "vital_type": "glucose", "value_primary": 104, "value_secondary": null, "tag": "Fasting", "status": "Optimal", "recorded_at": "..." },
    "status": "Optimal",
    "alert_triggered": null,
    "follow_up_prompt": null,
    "needs_personal_best": false,
    "points_earned": 10
  }
  ```
- **Errors:** `401`, `403`, `422`

#### `GET /devices` (Patient Only)
- **200 Response:** `{ "data": [{ "id": "uuid", "name": "Accu-Chek Guide", "device_type": "Glucometer", "connected": true, "last_synced_at": "..." }] }`

#### `POST /devices` (Patient Only)
- **Body:** `{ "name": "Accu-Chek Guide", "device_type": "Glucometer" }`
- **201 Response:** `{ "device": { ... } }`

#### `POST /devices/{id}/sync` (Patient Only)
- **Body:**
  ```json
  {
    "readings": [
      { "vital_type": "glucose", "value_primary": 142, "value_secondary": null, "tag": "After meal", "recorded_at": "2026-12-20T09:15:00Z" }
    ]
  }
  ```
- **Behavior:** Verifies device belongs to patient (`AND patient_id = req.user.id`). Deduplicates via `ON CONFLICT (device_id, recorded_at) WHERE device_id IS NOT NULL DO NOTHING`. Passes every newly inserted reading through the Alert Engine and updates `connected_devices.last_synced_at`.
- **200 Response:** `{ "synced_count": 1, "skipped_duplicates": 0, "alerts_triggered": [], "points_earned": 10 }`
- **Errors:** `401`, `403`, `404`, `422`

---

### 2.5 Medications & Adherence

#### `GET /medications` (Patient, Linked Caregiver/Doctor via `ConsentGuard: medication_data`)
- **Query:** `?patient_id=<uuid>` (required for Caregiver/Doctor)
- **200 Response:**
  ```json
  {
    "data": [
      {
        "id": "uuid",
        "name": "Metformin",
        "dose": "500 mg",
        "form": "pill",
        "repeat_rule": "daily",
        "times_json": ["08:00", "21:00"],
        "reminder_enabled": true,
        "today_logs": [
          { "id": "uuid", "scheduled_at": "2026-12-20T06:00:00Z", "status": "taken", "taken_at": "..." }
        ],
        "last_modified_by": null,
        "last_modified_at": null
      }
    ],
    "adherence_percent": 88
  }
  ```
  - `adherence_percent` is calculated consistently over the last 7 days of due doses (`taken` / (`taken` + `missed` + past-due `scheduled`)).

#### `POST /medications` (Patient Only)
- **Body:** `{ "name": "Metformin", "dose": "500 mg", "form": "pill", "repeat_rule": "daily", "times_json": ["08:00", "21:00"], "reminder_enabled": true }`
- **201 Response:** `{ "medication": { ... } }`
- **Errors:** `401`, `403`, `422`

#### `POST /medications/{id}/log` (Patient Only)
- **Body:** `{ "scheduled_at": "2026-12-20T06:00:00Z", "status": "taken" }` (`scheduled_at` optional)
- **Behavior:** Marks the matching log (`AND patient_id = req.user.id`) as `'taken'`. Idempotent if already `'taken'` (does NOT award duplicate points).
- **200 Response:** `{ "log": { ... }, "adherence_percent": 92, "points_earned": 10 }`
- **Errors:** `401`, `403`, `404`, `422`

---

### 2.6 Daily Check-ins, Symptoms & Lifestyle

#### `GET /checkins/questions` (Patient Only)
- **200 Response:** `{ "data": [{ "question_id": "meds_taken", "condition": "All", "text": "...", "options": ["yes", "no"], "red_flag_answer": "no" }] }`

#### `GET /checkins` (Patient, Linked Caregiver/Doctor via `ConsentGuard: symptoms_and_meals`)
- **Query:** `?patient_id=<uuid>&page=1&limit=20`
- **200 Response:** Paginated `{ "data": [DailyCheckin], "meta": {...} }`

#### `POST /checkins` (Patient Only)
- **Body:** `{ "feeling": "Good", "answers": [{ "question_id": "meds_taken", "answer": "yes" }], "note": "..." }`
- **201 Response:** `{ "checkin": { ... }, "alert_triggered": null, "points_earned": 15 }`
- **Errors:** `401`, `403`, `409` (`DUPLICATE_CHECKIN`), `422`

#### `GET /symptoms` (Patient, Linked Caregiver/Doctor via `ConsentGuard: symptoms_and_meals`)
- **Query:** `?patient_id=<uuid>&page=1&limit=20`
- **200 Response:** Paginated `{ "data": [SymptomLog], "meta": {...} }`

#### `POST /symptoms` (Patient Only)
- **Body:** `{ "symptoms": ["Dizziness", "Fatigue"], "severity": "Severe", "note": "Started after standing", "reading_id": "optional-uuid" }`
- **201 Response:** `{ "symptom_log": { ... }, "alert_triggered": { ... } }`
- **Errors:** `401`, `403`, `404` (invalid `reading_id` for patient), `422`

#### `POST /lifestyle/meals` (Patient Only)
- **Body:** `{ "meal_type": "Breakfast", "items": "Oatmeal with berries", "carbs": "35g", "hydration_liters": 0.5 }`
- **201 Response:** `{ "meal_log": { ... }, "points_earned": 5 }`

#### `POST /lifestyle/activity` (Patient Only)
- **Body:** `{ "activity_name": "Morning Walk", "duration_min": 30, "intensity": "Moderate", "sleep_hours": 7.5 }`
- **201 Response:** `{ "activity_log": { ... }, "points_earned": 10 }`

---

### 2.7 Alerts & Notifications

#### `GET /alerts` (All Auth; Caregiver/Doctor via `ConsentGuard`)
- **Query:** `?patient_id=<uuid>&severity=Critical|Warning|Reminder&page=1&limit=20`
- **Behavior:**
  - `Patient`: returns own alerts (`403` if passing another patient's ID).
  - `Caregiver` / `Doctor`: if `?patient_id=` is passed -> `ConsentGuard` checks active link (`403` if none/revoked). If `?patient_id=` is omitted -> returns alerts across ALL actively linked patients (`JOIN patient_links pl ... WHERE pl.revoked_at IS NULL`). Never filters out dismissed alerts!
- **200 Response:** Paginated `{ "data": [{ "id": "uuid", "patient_id": "uuid", "patient_name": "Ahmed", "reading_id": "uuid", "severity": "Critical", "title": "...", "detail": "...", "patient_acknowledged_at": null, "created_at": "..." }], "meta": {...} }`

#### `POST /alerts/{id}/dismiss` (Patient Only)
- **Behavior:** Sets `patient_acknowledged_at = NOW()` (`AND patient_id = req.user.id`). **Never deletes the alert.**
- **200 Response:** `{ "acknowledged_at": "2026-12-20T09:35:00Z" }`
- **Errors:** `401`, `403`, `404`

#### `GET /notifications` (All Auth — User's Own Inbox)
- **Query:** `?page=1&limit=20`
- **200 Response:** `{ "data": [Notification], "unread_count": 3, "meta": {...} }`

#### `POST /notifications/read-all` (All Auth — User's Own Inbox)
- **200 Response:** `{ "updated_count": 3 }`

---

### 2.8 Reports & Doctor Plan / Medications

#### `GET /patients/{id}/reports` (Patient, Linked Caregiver/Doctor via `ConsentGuard: reports_and_ai`)
- **Query:** `?range=daily|weekly|monthly` (optional `quarterly`, default `weekly`)
- **200 Response:**
  ```json
  {
    "range": "weekly",
    "series": [{ "timestamp": "2026-12-14T08:00:00Z", "label": "Dec 14", "value": 108, "vital_type": "glucose" }],
    "average": 114.2,
    "highest": 148,
    "lowest": 84,
    "tir_percent": 82,
    "tir_target_range": { "low": 70, "high": 180 },
    "time_below_70_percent": 0,
    "time_below_54_percent": 0,
    "adherence_percent": 90
  }
  ```

#### `POST /patients/{id}/reports/export` (Patient, Linked Caregiver/Doctor via `ConsentGuard: reports_and_ai`)
- **Body:** `{ "range": "weekly", "format": "pdf" | "json" }`
- **200 Response:** `{ "download_url": "/api/v1/reports/exports/<token>", "expires_at": "..." }`

#### `GET /doctor/patients` (Doctor Only)
- **Query:** `?search=&page=1&limit=20`
- **200 Response:**
  ```json
  {
    "data": [
      { "id": "uuid", "name": "Ahmed Ali", "age": 34, "conditions": ["Diabetes"], "status": "Needs attention", "latest_glucose": 286, "adherence_percent": 75 }
    ],
    "meta": { "page": 1, "limit": 20, "total": 12, "has_next": false }
  }
  ```

#### `GET /patients/{id}/plan` (Patient, Linked Caregiver/Doctor via `ConsentGuard` active link)
- **200 Response:** `{ "patient_id": "uuid", "doctor_id": "uuid", "doctor_name": "...", "thresholds": { ... }, "checkin_required": true, "notify_caregiver": true, "fluid_limit_liters": null, "plan_notes": "...", "follow_up_tasks": [...], "updated_at": "..." }`

#### `PUT /patients/{id}/plan` (Doctor Only + Active `patient_links`)
- **Body:** `{ "thresholds": { ... }, "checkin_required": true, "notify_caregiver": true, "fluid_limit_liters": 1.5, "plan_notes": "...", "follow_up_tasks": [...] }`
- **200 Response:** `{ "plan": { ... }, "change_log_id": "uuid" }`

#### `POST /patients/{id}/medications` (Doctor Only + Active `patient_links`)
- **Body:** `{ "name": "Insulin Glargine", "dose": "14 units", "form": "injection", "repeat_rule": "daily", "times_json": ["22:00"], "reminder_enabled": true }`
- **201 Response:** `{ "medication": { ... }, "change_log_id": "uuid" }`

#### `PUT /patients/{id}/medications/{medId}` (Doctor Only + Active `patient_links`)
- **Body:** `{ "name": "Metformin XR", "dose": "1000 mg", "form": "pill", "repeat_rule": "daily", "times_json": ["08:00", "20:00"], "reminder_enabled": true, "is_active": true }` (all fields optional; `AND patient_id = req.params.id` enforced!)
- **200 Response:** `{ "medication": { ... }, "change_log_id": "uuid" }`

---

### 2.9 AI Assistant & Rewards

#### `POST /ai/chat` (Patient Only)
- **Rate Limit:** 20 req / 15 min per user (`429 RATE_LIMIT_EXCEEDED`).
- **Body:** `{ "message": "Summarize my week" }`
- **200 Response:** `{ "reply": "...", "disclaimer": "Summaries and patterns based on your recorded data only. This is not medical advice or a diagnosis." }`
- **Errors:** `401`, `403`, `422`, `429`

#### `GET /rewards` (Patient Only)
- **200 Response:** `{ "points": 1240, "streak_days": 7, "badges": [...], "offers": [...] }`

#### `POST /rewards/redeem` (Patient Only)
- **Body:** `{ "offer_id": "uuid" }`
- **200 Response:** `{ "voucher_code": "FSK-9A4B-7210", "remaining_points": 740 }`
- **Errors:** `401`, `403`, `404`, `409` (`INSUFFICIENT_POINTS`), `422`

---

## 3. Supporting Endpoints (Required by Mobile UI & Security)

| Method | Path | Role | Purpose |
|---|---|---|---|
| `POST` | `/auth/reset-password` | Public | Verify 6-digit OTP from `password_reset_tokens` (`{ email, code, new_password }`), update `password_hash`, mark token used, revoke old `refresh_tokens` |
| `PATCH` | `/users/preferences` | Any Auth | Update `language` (`'en'\|'ar'`) and `timezone` (IANA string) from Settings screen 22/36 |
| `POST` | `/users/push-token` | Any Auth | Register/upsert FCM `{ fcm_token, platform }` |
| `DELETE` | `/users/push-token` | Any Auth | Remove FCM token on logout |
| `GET` | `/caregiver/patients` | Caregiver Only | Paginated list of actively linked patients (`ConsentGuard` approved links) for `/caregiver-home` and `/caregiver-patients` |
| `GET` | `/lifestyle` | Patient, Linked* | Fetch recent `meal_logs`, `activity_logs`, today's `hydration_liters` total, `sleep_hours`, and dynamic reference targets (including `fluid_limit_liters` override) |
| `GET` | `/ai/history` | Patient Only | Paginated chat history (`?page=1&limit=20`) from `ai_messages` |
| `DELETE` | `/medications/{id}` | Patient Only | Deactivate (`is_active = false`) a patient-owned medication |
| `GET` | `/reports/exports/{token}` | Patient, Linked* | Verifies `report_exports.expires_at > NOW()` AND `ConsentGuard: reports_and_ai` on `report_exports.patient_id`, then streams the PDF/JSON file |

---

## 4. Flutter Mobile ↔ Backend Field Mapping Appendix

Because the Flutter prototype (`origin/main`: `lib/data/app_state.dart`, `lib/caregiver/models/models.dart`, `lib/screens/`) uses UI display strings in memory, the Mobile integration layer MUST map between Flutter labels and API values:

| Concept | Flutter UI Value (`origin/main`) | Backend API Enum / Key |
|---|---|---|
| Condition: Heart failure | `'Heart failure'` | `'HeartFailure'` |
| Diabetes type | `'Type 1 Diabetes'` / `'Type 2 Diabetes'` | `'Type 1'` / `'Type 2'` |
| Permission: Glucose | `'Glucose readings'` | `'glucose_readings'` |
| Permission: BP & Weight | `'Blood pressure & weight'` | `'bp_and_weight'` |
| Permission: Meds | `'Medication data'` | `'medication_data'` |
| Permission: Symptoms & Meals | `'Symptoms & meals'` | `'symptoms_and_meals'` |
| Permission: Reports & AI | `'Reports & AI insights'` | `'reports_and_ai'` |
| Activity intensity | `'Light'` / `'Moderate'` / `'Intense'` | `'Low'` / `'Moderate'` / `'High'` |
| Report range filter | `'7 days'` / `'30 days'` / `'3 months'` | `'weekly'` / `'monthly'` / `'quarterly'` (plus `'daily'`) |
| Patient status (`Doctor` / `Caregiver`) | `PatientStatus.stable` / `PatientStatus.needsAttention` | `'Stable'` / `'Needs attention'` |
| Alert type (`Caregiver` model) | `AlertType.critical` / `medication` / `reading` | Mapped from `alerts.severity` (`Critical`, `Warning`, `Reminder`) + `title` |
