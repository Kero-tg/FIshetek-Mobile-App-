# 03 — Business Logic, Clinical Engines & Background Workers

> **Scope:** Deep implementation specifications for every non-trivial engine, middleware, background worker, and safety guardrail in the **FiS7etk** backend (`Node.js + JavaScript + pg`).

---

## 1. ConsentGuard & RBAC Decision Engine (`src/middleware/consentGuard.js`)

### 1.1 Middleware Pipeline
Every protected route chains middleware in this exact order:
1. `authGuard` — Validates Bearer JWT Access Token, loads `{ id, role, language, timezone }` via `users.repository.js`, sets `req.user`. Returns `401` if invalid/expired.
2. `roleGuard(...allowedRoles)` — Verifies `req.user.role` is in `allowedRoles`. Returns `403` otherwise.
3. `validate(validatorSchemas)` — Runs Zod schemas on `params`, `query`, `body`; places parsed result on `req.validated`.
4. `consentGuard({ category, mode, optionalPatientId })` — Resolves target `patientId` (from `req.validated.params.id`, `req.validated.query.patient_id`, or `req.user.id`).
   - If `req.user.role === 'Patient'`:
     - Verify `patientId === req.user.id`; if someone passes another patient's ID -> `403 FORBIDDEN`.
     - If `mode === 'doctor_write'` -> `403 FORBIDDEN`.
   - If `req.user.role === 'Caregiver'` or `'Doctor'`:
     - If `optionalPatientId === true` and `patientId` is omitted (used on `GET /alerts`): attach `req.linkedPatientScope = true` so `alerts.repository.js` joins active `patient_links` (`WHERE pl.linked_user_id = $1 AND pl.revoked_at IS NULL`).
     - Otherwise `patientId` MUST be present (`422` if missing).
     - Query `links.repository.findActiveLink(patientId, req.user.id)` (`WHERE patient_id = $1 AND linked_user_id = $2 AND revoked_at IS NULL`).
     - If no row -> `403 CONSENT_DENIED`.
     - Attach `req.patientLink = link` (so services/repositories can filter dynamically when needed, e.g., `GET /vitals` without `type`).
     - If `mode === 'write'`:
       - If `req.user.role === 'Caregiver'` -> `403 FORBIDDEN` (Caregivers are strictly read-only).
       - If `req.user.role === 'Doctor'` and route is NOT `PUT /patients/:id/plan`, `POST /patients/:id/medications`, or `PUT /patients/:id/medications/:medId` -> `403 FORBIDDEN`.
     - If `category` is specified (for reads):
       - Inspect `link.permissions_json[category]`.
       - **ONLY `"Allowed"` passes.** Both `"Not shared"` and `"Ask first"` return `403 CONSENT_DENIED`.

### 1.2 Permission Category Mapping per Endpoint

| Endpoint | `Patient` | `Caregiver` (Active Link) | `Doctor` (Active Link) | Permission Key Checked |
|---|---|---|---|---|
| `GET /vitals?type=glucose` | Own | Read if Allowed | Read if Allowed | `glucose_readings` |
| `GET /vitals?type=bp\|weight\|spo2\|pef\|pulse\|resp_rate` | Own | Read if Allowed | Read if Allowed | `bp_and_weight` |
| `GET /vitals` (`type` omitted) | Own | Read permitted types | Read permitted types | SQL filters `glucose` by `glucose_readings === 'Allowed'` & others by `bp_and_weight === 'Allowed'`; if both denied -> `403` |
| `GET /medications` | Own | Read if Allowed | Read if Allowed | `medication_data` |
| `GET /checkins`, `GET /symptoms`, `GET /lifestyle` | Own | Read if Allowed | Read if Allowed | `symptoms_and_meals` |
| `GET /patients/:id/reports`, `POST /patients/:id/reports/export`, `GET /reports/exports/:token` | Own | Read if Allowed | Read if Allowed | `reports_and_ai` |
| `GET /patients/:id/plan` | Own | Read (Active link) | Read (Active link) | Active link only |
| `GET /alerts` | Own | Read (Active link(s)) | Read (Active link(s)) | Active link only |
| `PUT /patients/:id/plan` | `403` | `403` | **Write** (Active link) | Active link + Doctor role |
| `POST/PUT /patients/:id/medications*` | `403` | `403` | **Write** (Active link) | Active link + Doctor role |
| `POST /vitals`, `/checkins`, `/symptoms`, `/lifestyle/*`, `/alerts/:id/dismiss`, `/ai/*`, `/rewards/*` | **Write/Use** | `403` | `403` | Patient only |

---

## 2. Clinical Threshold & Alert Engine (`src/modules/alerts/alertEngine.service.js`)

### 2.1 Resolving Patient Thresholds (`NULL` Fallback Rule)
Load `follow_up_plans` and `patient_conditions` via `alerts.repository.js`. Resolve effective thresholds using `??` fallback:

```js
// src/config/clinicalDefaults.js
export function resolvePlanThresholds(plan, conditionsSet) {
  const hasCOPD = conditionsSet.has('COPD');
  return {
    glucose_critical_low: plan?.glucose_critical_low ?? 54,
    glucose_low: plan?.glucose_low ?? 70,
    tir_high: plan?.tir_high ?? 180,
    glucose_high: plan?.glucose_high ?? 250,
    bp_systolic_high: plan?.bp_systolic_high ?? 180,
    bp_diastolic_high: plan?.bp_diastolic_high ?? 120,
    bp_systolic_low: plan?.bp_systolic_low ?? 90,
    bp_diastolic_low: plan?.bp_diastolic_low ?? 60,
    spo2_critical_low: plan?.spo2_critical_low ?? (hasCOPD ? 88 : 90),
    pef_yellow_percent: plan?.pef_yellow_percent ?? 80,
    pef_red_percent: plan?.pef_red_percent ?? 50,
    hf_weight_gain_24h_kg: plan?.hf_weight_gain_24h_kg ?? 1.0,
    hf_weight_gain_7d_kg: plan?.hf_weight_gain_7d_kg ?? 2.3,
    checkin_required: plan?.checkin_required ?? true,
    notify_caregiver: plan?.notify_caregiver ?? true,
    fluid_limit_liters: plan?.fluid_limit_liters ?? null,
  };
}
```

### 2.2 Vital Evaluation Rules (By `vital_type`)

1. **`glucose` (`mg/dL`)**:
   - `val < glucose_critical_low` (54) or `val > glucose_high` (250) -> `status = 'Critical'`, `severity = 'Critical'`
   - `glucose_critical_low <= val < glucose_low` (54–69) -> `status = 'Warning'`, `severity = 'Warning'`
   - `glucose_low <= val <= tir_high` (70–180) -> `status = 'Optimal'` (if `80 <= val <= 130`) else `'In target'`, **no alert**
   - `tir_high < val <= glucose_high` (181–250) -> `status = 'Above target'`, **no alert**

2. **`bp` (`value_primary` = systolic, `value_secondary` = diastolic, `mmHg`)**:
   - **High BP (check first):**
     - `sys >= bp_systolic_high` (180) OR `dia >= bp_diastolic_high` (120) -> `status = 'Critical'`, `severity = 'Critical'` (immediate on first reading)
     - Else if `sys >= 140` OR `dia >= 90` -> `status = 'Warning'`, `severity = 'Warning'`
   - **Low BP:**
     - Else if `sys < bp_systolic_low` (90) OR `dia < bp_diastolic_low` (60) -> `status = 'Warning'`, `severity = 'Warning'`, **`follow_up_prompt = 'low_bp_symptoms'`**
   - Else -> `status = 'In target'`, **no alert**

3. **`weight` (`kg`) — Heart Failure Watch**:
   - Update `patient_profiles.weight_kg` if this reading is the latest weight (`recorded_at` >= latest existing).
   - If `conditionsSet.has('HeartFailure')`:
     - Query `vitals.repository.getWeightBaselines(patientId, recordedAt, client)`:
       - Compare against lowest/reference weight in `[recorded_at - 24h, recorded_at)`: gain `>= hf_weight_gain_24h_kg` (`1.0 kg`) -> `severity = 'Warning'`, `status = 'Warning'`.
       - Compare against reference weight closest to `recorded_at - 7 days` (`[recorded_at - 8d, recorded_at - 6d]`): gain `>= hf_weight_gain_7d_kg` (`2.3 kg`) -> `severity = 'Warning'`, `status = 'Warning'`.
     - **Never Critical from weight alone** (escalates only via `POST /symptoms` with `reading_id` + severe shortness of breath / chest pain).
   - Otherwise -> `status = 'Stable'`, **no alert**.

4. **`pef` (`L/min`, Asthma)**:
   - Load `patient_profiles.pef_personal_best`.
   - If `pef_personal_best == null`:
     - Do **NOT** create any alert.
     - Return `status = 'Baseline needed'`, `needs_personal_best = true`.
   - Else `pct = (value_primary / pef_personal_best) * 100`:
     - `pct < pef_red_percent` (50%) -> `status = 'Critical'`, `severity = 'Critical'`
     - `pct < pef_yellow_percent` (80%) -> `status = 'Warning'`, `severity = 'Warning'`
     - `pct >= pef_yellow_percent` -> `status = 'In target'`, **no alert**

5. **`spo2` (`%`)**:
   - If `conditionsSet.has('COPD')`:
     - `val < spo2_critical_low` (88) -> `status = 'Critical'`, `severity = 'Critical'`
     - `val >= 88` -> `status = 'In target'`, **no warning alert**
   - Else (non-COPD patient):
     - `val < spo2_critical_low` (90) -> `status = 'Critical'`, `severity = 'Critical'`
     - `90 <= val <= 94` -> `status = 'Warning'`, `severity = 'Warning'`
     - `val >= 95` -> `status = 'Optimal'`, **no alert**

6. **`pulse` & `resp_rate`**:
   - `pulse`: `< 40` or `> 130` -> `Critical`; `40–49` or `111–130` -> `Warning`; `50–110` -> `In target`.
   - `resp_rate`: `< 8` or `> 30` -> `Critical`; `8–11` or `21–30` -> `Warning`; `12–20` -> `In target`.

### 2.3 Alert Routing & Notification Side-Effects
- **`Warning` Alert:**
  - Insert `alerts` (`severity = 'Warning'`).
  - Dispatch in-app notification + Push (FCM) to: Patient (`warning_alert`), all actively linked Doctors (`warning_alert`), and all actively linked Caregivers ONLY IF `thresholds.notify_caregiver === true`.
  - Do **NOT** send SMS.
- **`Critical` Alert:**
  - Insert `alerts` (`severity = 'Critical'`).
  - Return `alert_triggered` in HTTP response so Patient app opens Screen 20.
  - Dispatch in-app notification + Push (FCM) to all actively linked Doctors (`critical_alert`).
  - If `thresholds.notify_caregiver === true && patient_profiles.emergency_alerts_auto_share === true`:
    - For every actively linked Caregiver -> insert notification + send FCM Push + **SMS** to Caregiver's `users.phone` (if present).

### 2.4 Symptom Escalation (`POST /symptoms`)
- Save `symptom_logs` row (including optional `reading_id`) via `symptoms.repository.js`.
- **When `reading_id` is provided:**
  - Verify `reading_id` belongs to `req.user.id` (`404` otherwise).
  - **Low-BP Escalation:** Reading is `bp` with (`sys < bp_systolic_low || dia < bp_diastolic_low`) AND (`symptoms` contains `'Fainting'`, `'Confusion'`, `'Dizziness'`, `'Severe dizziness'`, `'Weakness'`, or `'Severe weakness'` OR `severity === 'Severe'`).
  - **HF Weight-Gain Escalation:** Existing `Warning` alert for weight `reading_id` AND (`symptoms` contains `'Shortness of breath'` or `'Chest pain'`) AND `severity === 'Severe'`.
  - If either matches: update that `Warning` alert via `alerts.repository.escalateAlertToCritical(alertId, symptomLog.id, detailAppend, client)` (or insert `Critical` alert if none existed), then trigger **Critical** routing!
- **Standalone Severe Symptoms (no escalation match):**
  - If `severity === 'Severe'`:
    - High-risk symptoms (`'Chest pain'`, `'Shortness of breath'`, `'Fainting'`) -> `Critical` alert + Critical routing.
    - Other severe symptoms -> `Warning` alert + Warning routing.

---

## 3. Daily Check-in Shared Question Bank (`src/constants/checkinQuestions.js`)

### 3.1 Canonical 11-Question Bank
Seeded into `checkin_questions` and queried by `checkins.repository.getQuestionsForPatient(patientId, language)`:

| Order | `question_id` | `applies_to` | Options | `red_flag_answer` | English Text (`text_en`) |
|---|---|---|---|---|---|
| 1 | `meds_taken` | `["ALL"]` | `["yes","no"]` | `"no"` | Did you take all your scheduled medications today? |
| 2 | `dm_hypo_symptoms` | `["Diabetes"]` | `["yes","no"]` | `"yes"` | Did you feel low-sugar symptoms (shaking, cold sweat, dizziness, sudden strong hunger)? |
| 3 | `dm_thirst_urination` | `["Diabetes"]` | `["yes","no"]` | `"yes"` | Were you much thirstier than usual or urinating more often? |
| 4 | `htn_dizzy_headache` | `["Hypertension"]` | `["yes","no"]` | `"yes"` | Do you have a severe headache or dizziness? |
| 5 | `htn_chest_vision` | `["Hypertension"]` | `["yes","no"]` | `"yes"` | Did you have chest pain or pressure, or changes in your vision? |
| 6 | `breath_worse` | `["HeartFailure","COPD","Asthma"]` | `["yes","no"]` | `"yes"` | Is your shortness of breath worse than usual? |
| 7 | `night_breathing` | `["HeartFailure","Asthma"]` | `["yes","no"]` | `"yes"` | Did you wake up at night short of breath, or need extra pillows to sleep? |
| 8 | `cough_wheeze` | `["Asthma","COPD"]` | `["yes","no"]` | `"yes"` | Is your cough or wheezing worse than usual? |
| 9 | `hf_swelling` | `["HeartFailure"]` | `["yes","no"]` | `"yes"` | Is there new or increased swelling in your legs, feet, or belly? |
| 10 | `as_rescue_use` | `["Asthma"]` | `["0","1-2","3+"]` | `"3+"` | How many times did you use your rescue inhaler today? |
| 11 | `copd_sputum_change` | `["COPD"]` | `["yes","no"]` | `"yes"` | Did the color or amount of your sputum change? |

### 3.2 Red-Flag Evaluation (`POST /checkins`)
1. Compute `checkin_date` = today's `YYYY-MM-DD` in `req.user.timezone`.
2. Insert into `daily_checkins` (`UNIQUE (patient_id, checkin_date)` -> PG `23505` mapped to `409 DUPLICATE_CHECKIN`).
3. Match submitted answers against `checkin_questions.red_flag_answer`:
   - `redFlags.length > 0 && feeling === 'Not well'` -> `Critical` alert (`checkin_id` linked) + Critical routing.
   - `redFlags.length > 0` -> `Warning` alert (`checkin_id` linked) + Warning routing.
4. Award `+15` points + update daily streak & badges via `gamificationService`.

---

## 4. Lifestyle Targets (`sleep_hours` & `hydration_liters`)

Returned by `GET /lifestyle`:
- **Sleep Target:** `7.0` hours/night minimum; normal range `7–9` hours.
- **Hydration Target (`hydration_target_liters`):**
  1. If `follow_up_plans.fluid_limit_liters !== null` -> `hydration_target_liters = fluid_limit_liters`, `is_fluid_restricted = true`.
  2. Else from `patient_profiles.gender`: `'Female'` -> `2.2` L, `'Male'` -> `3.0` L, else `2.6` L (`is_fluid_restricted = false`).

---

## 5. Medications, Schedule Generation & Missed-Dose Cron Worker

### 5.1 Daily Schedule Generation & Doctor Regeneration
- On medication creation (`POST /medications` or `POST /patients/:id/medications`) and daily via `dailyScheduleWorker.js`:
  - Convert each `"HH:mm"` in `times_json` on the patient's local date (`users.timezone`) into UTC `TIMESTAMPTZ`.
  - Repository executes `INSERT INTO medication_logs (...) VALUES (...) ON CONFLICT (medication_id, scheduled_at) DO NOTHING`.
- On Doctor medication update (`PUT /patients/:id/medications/:medId`):
  - Inside `withTransaction`: delete ONLY future `'scheduled'` logs (`DELETE FROM medication_logs WHERE medication_id = $1 AND status = 'scheduled' AND scheduled_at > NOW()`), then regenerate upcoming `scheduled` logs for today. Past `taken` or `missed` logs are NEVER altered.

### 5.2 Idempotent Dose Logging (`POST /medications/:id/log`)
- Repository checks `medications` ownership (`WHERE id = $1 AND patient_id = $2 AND is_active = TRUE` -> `404` if missing).
- Updates matching `'scheduled'` (or `'missed'`) log to `status = 'taken', taken_at = NOW()`.
- **Idempotency:** Only award `+10` points if a row transitioned from `'scheduled'`/`'missed'` -> `'taken'` (or first ad-hoc log for `as_needed` meds). Re-logging an already `'taken'` dose returns `200` with `points_earned: 0`.

### 5.3 Missed-Dose Cron Worker (`src/jobs/missedDoseWorker.js`)
- Schedule: Every 15 minutes (`*/15 * * * *`).
- Atomic SQL inside `medications.repository.markOverdueDosesMissed(graceMinutes = 60)`:
  ```sql
  UPDATE medication_logs ml
  SET status = 'missed'
  FROM medications m
  WHERE ml.medication_id = m.id
    AND ml.status = 'scheduled'
    AND ml.scheduled_at <= NOW() - ($1 * INTERVAL '1 minute')
    AND m.is_active = TRUE
  RETURNING ml.id, ml.patient_id, ml.scheduled_at, m.name AS med_name, m.dose;
  ```
- For each transitioned row: insert `alerts` (`severity = 'Reminder'`) and notify Patient (`missed_medication`) + linked Doctors + linked Caregivers (if `notify_caregiver` is true).

### 5.4 Consistent 7-Day Adherence Formula
- Computed in `medications.repository.calculateAdherence(patientId, days = 7)` over `medication_logs` where `scheduled_at BETWEEN NOW() - ($2 * INTERVAL '1 day') AND NOW()` and `status IN ('taken', 'missed', 'scheduled')` (for past-due scheduled logs):
  - `dueCount = takenCount + missedCount + pastDueScheduledCount`
  - If `dueCount === 0` -> `100`; else `Math.round((takenCount / dueCount) * 100)`.

---

## 6. Reports, TIR% & Doctor Patient Status

### 6.1 Reports (`GET /patients/:id/reports?range=daily|weekly|monthly|quarterly`)
- SQL aggregation in `reports.repository.js`:
  - `average`, `highest`, `lowest` (`null` if 0 readings).
  - `tir_percent`: `%` of glucose readings where `glucose_low <= value_primary <= tir_high` (defaults `70–180`).
  - `time_below_70_percent`: `%` `< glucose_low` (target `< 4%`).
  - `time_below_54_percent`: `%` `< glucose_critical_low` (target `< 1%`).
  - `adherence_percent`: calculated over the same range window.

### 6.2 Doctor Dashboard Status (`GET /doctor/patients`)
- A linked patient has status `"Needs attention"` if ANY of the following is true:
  1. Unacknowledged `Critical` alert exists (`severity = 'Critical' AND patient_acknowledged_at IS NULL`).
  2. Any `Critical` alert created in the last 24 hours.
  3. 7-day `adherence_percent < 70`.
- Otherwise `"Stable"`.

---

## 7. Gamification, Streaks, Badges & `FOR UPDATE` Rewards

### 7.1 Points & Daily Streak (`src/modules/rewards/gamification.service.js`)
- Points: Vital `+10`, Check-in `+15`, Med taken `+10`, Meal `+5`, Activity `+10`.
- Runs inside the caller's `withTransaction` via `rewards.repository.updatePointsAndStreak(patientId, points, localDate, yesterdayDate, client)`:
  - If `last_streak_date === localDate`: keep `streak_days`.
  - If `last_streak_date === yesterdayDate`: `streak_days += 1`, `last_streak_date = localDate`.
  - Else: `streak_days = 1`, `last_streak_date = localDate`.
- **`dailyStreakWorker.js`:** Runs hourly; resets `streak_days = 0` for patients whose local yesterday has passed without activity (`last_streak_date < yesterday_in_patient_tz`).
- **Badges:** Checks unearned badges (`STREAK_7`, `TARGET_MASTER`, `CHECKIN_PRO`, `ACTIVITY_HERO`) and inserts into `user_badges ON CONFLICT DO NOTHING`.

### 7.2 Atomic Voucher Redemption (`rewards.repository.js` + `rewards.service.js`)
```js
export async function redeemOfferTransaction(patientId, offerId, generateVoucherCode) {
  return withTransaction(async (client) => {
    const { rows: profileRows } = await client.query(
      `SELECT user_id, points FROM patient_profiles WHERE user_id = $1 FOR UPDATE`,
      [patientId]
    );
    const profile = profileRows[0];
    if (!profile) throw new AppError(404, 'NOT_FOUND', 'Patient profile not found');

    const { rows: offerRows } = await client.query(
      `SELECT id, points_cost FROM reward_offers WHERE id = $1 AND is_active = TRUE`,
      [offerId]
    );
    const offer = offerRows[0];
    if (!offer) throw new AppError(404, 'NOT_FOUND', 'Reward offer not found');

    if (profile.points < offer.points_cost) {
      throw new AppError(409, 'INSUFFICIENT_POINTS', 'Not enough points to redeem this offer');
    }

    const { rows: updatedRows } = await client.query(
      `UPDATE patient_profiles SET points = points - $1 WHERE user_id = $2 RETURNING points`,
      [offer.points_cost, patientId]
    );

    const voucherCode = generateVoucherCode();
    await client.query(
      `INSERT INTO reward_redemptions (patient_id, offer_id, points_spent, voucher_code)
       VALUES ($1, $2, $3, $4)`,
      [patientId, offer.id, offer.points_cost, voucherCode]
    );

    return { voucher_code: voucherCode, remaining_points: updatedRows[0].points };
  });
}
```

---

## 8. Non-Diagnostic AI Assistant (`POST /ai/chat`)

1. **Role Guard:** `Patient` ONLY (`403` for Caregiver/Doctor).
2. **Context Aggregation (`ai.repository.js`):** Fetches last 30d vitals stats & recent alerts, 14d medication adherence, 7d symptoms/check-ins/lifestyle, active `follow_up_plans` targets, and last 6 messages from `ai_messages`.
3. **System Prompt (`aiSafety.service.js`):**
   - Strictly forbids diagnosing, prescribing, or advising dose changes.
   - Summarizes recorded data only; responds in the language of the user's message / `users.language` (`en` or `ar`).
4. **Post-Generation Safety Filter:**
   - Scans LLM reply for diagnostic/dosage patterns (English & Arabic, e.g., `"increase your dose"`, `"stop taking"`, `"you have"`, `"زود الجرعة"`, `"وقف الدوا"`). Replaces unsafe replies with a deterministic safe data summary advising doctor follow-up.
5. **Persistence & Mandatory Disclaimer:**
   - Saves `user` and `assistant` messages to `ai_messages` and always returns localized `disclaimer`.
