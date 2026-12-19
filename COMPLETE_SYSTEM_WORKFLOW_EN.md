# Complete System Guide and Master Workflow — **FiS7etk** App
> **Purpose of this file:** A complete, illustrated reference for personal review and for handing over to the Backend team and the Mobile team (`Enhanced 2`). It explains every app screen, every logical step on the Mobile and Backend sides, the full database design (ERD), and the required APIs.
> **Approved references:** `Group_E_Phase1_FINAL.pdf` · `Group_E_Phase2.pdf` · `Group_E_Phase2_Documentation.md` · app code in `Enhanced 2/lib/`

---

## 1. System Architecture Overview

The system connects **3 interfaces inside the same mobile app** (`Patient`, `Caregiver`, `Doctor`) to **one unified Backend API** that controls permissions, analytics, critical alerts, and the AI assistant.

```mermaid
flowchart LR
    subgraph Mobile["Mobile App - Flutter (Enhanced 2)"]
        P["Patient Flow (22 Screens)"]
        C["Caregiver Flow (7 Screens)"]
        D["Doctor Flow (7 Screens)"]
        BLE["BLE / Smart Devices"]
    end

    subgraph Backend["Backend Server (REST API + Workers)"]
        AUTH["Auth & JWT Service"]
        RBAC["Consent & RBAC Guard"]
        CORE["Vitals, Meds & Check-in API"]
        ALERT["Threshold & Alert Engine"]
        CRON["Background Scheduler (Missed Meds / Streaks)"]
        REPORT["Analytics & TIR Engine"]
        AI["AI Summarizer (Non-Diagnostic)"]
    end

    subgraph Infra["Database & External Services"]
        DB[("PostgreSQL Database")]
        FCM["Push Notifications (FCM) + SMS"]
        LLM["LLM Provider"]
    end

    P --> AUTH
    C --> AUTH
    D --> AUTH
    BLE --> P

    AUTH --> RBAC
    RBAC --> CORE
    RBAC --> REPORT
    RBAC --> AI

    CORE --> ALERT
    CORE --> DB
    ALERT --> DB
    ALERT --> FCM
    CRON --> DB
    CRON --> FCM
    REPORT --> DB
    AI --> DB
    AI --> LLM
```

---

## 2. Registration, Login and Role Selection (Auth & Onboarding Flow)

### Step-by-step exchange (Mobile ↔ Backend)
1. **Splash (`/`)**: The mobile app checks for a locally stored `access_token`:
   - If none exists → open `Onboarding` (`/onboarding`), then `Login` (`/login`) or `Register` (`/register`).
   - If one exists → the app calls `GET /auth/me`; the backend returns `{ user_id, role, profile_complete, conditions }`.
2. **Register / Login / Session refresh (`/login`, `/register`)**:
   - The app sends `POST /auth/register` (name, email, password), `POST /auth/login`, or `POST /auth/google` (Google ID Token).
   - The backend validates the data (password hashed with `bcrypt` or `argon2`) and returns `access_token` + `refresh_token`.
   - When the `access_token` expires (`401`), the app calls `POST /auth/refresh` with the `refresh_token` to get a new token. On logout it calls `POST /auth/logout` to revoke the `refresh_token`.
3. **Role selection (`/role`)**:
   - The user chooses `Patient`, `Caregiver`, or `Doctor`.
   - The app sends `POST /users/role` to save the role in the `users` table.
4. **Profile setup and condition selection (Dynamic Disease Profiling)**:
   - **If Patient (`/profile` → `/conditions` → `/diabetes`)**:
     - Enters: name, date of birth, gender, height, weight, emergency contact (optional).
     - The backend creates a `patient_profiles` record and generates a unique 6-digit `share_code` (for example `482915`) plus an invite link.
     - The patient selects one or more of the five conditions: `Diabetes`, `Hypertension`, `Asthma`, `Heart Failure`, `COPD`.
     - **Logic rule:** if `Diabetes` is selected → the app opens the `/diabetes` screen to choose `Type 1`, `Type 2`, or `Skip`; otherwise it goes straight to `/home`.
   - **If Caregiver (`/caregiver-profile`)**: enters name, phone, relationship → goes to `/caregiver-link`.
   - **If Doctor (`/doctor-profile`)**: enters name, phone, specialty/clinic, license number → goes to `/doctor-request`.

```mermaid
flowchart TD
    S["01 Splash (/)"] --> T{"Token Exists?"}
    T -- No --> OB["02 Onboarding -> 03 Login / 04 Register"]
    T -- Yes --> ME["GET /auth/me"]
    OB --> AUTH["POST /auth/login or /register or /google"]
    AUTH --> ROLE{"Role Set?"}
    ME --> ROLE
    ROLE -- No --> R5["05 Role Selection (POST /users/role)"]
    ROLE -- Yes --> CHECK{"Which Role?"}
    R5 --> CHECK

    CHECK -- Patient --> PP["06 Patient Profile (PUT /patients/profile)\nGenerate unique share_code"]
    PP --> COND["07 Select Conditions (PUT /patients/conditions)"]
    COND --> DIAB{"Diabetes Selected?"}
    DIAB -- Yes --> DT["08 Diabetes Type (Type 1 / Type 2 / Skip)"]
    DIAB -- No --> PH["09 Patient Home (/home)"]
    DT --> PH

    CHECK -- Caregiver --> CP["23 Caregiver Profile -> 24 Link Patient"]
    CHECK -- Doctor --> DP["23 Doctor Profile -> 24 Request Access"]
```

---

## 3. Consent Loop and Permissions (Consent Loop & RBAC)

> **Golden rule:** No `Caregiver` or `Doctor` can see any patient data before the patient explicitly approves. A `Caregiver` can never modify any patient data. A `Doctor` can modify only the follow-up plan and the patient's medications (see ConsentGuard rule 4); every other write returns `403 Forbidden`.

### How it works, step by step
1. **Link request (`24 Request Access`)**:
   - The Caregiver or Doctor enters the patient's `share_code` (or opens the invite link) and taps send.
   - The backend (`POST /links/request`) looks up the patient by code:
     - Wrong code → returns `404` (`invalid`).
     - Valid code → creates a `link_requests` record with status `pending` and sends a Push Notification to the patient.
2. **Patient response (`21 Sharing & Permissions`)**:
   - The patient sees pending requests (`GET /links/requests`) and taps `Approve` or `Decline` (`POST /links/requests/{id}/respond`).
   - **On `Approve`**:
     - The backend sets the status to `approved` and creates a `patient_links` relationship with the default permissions.
     - It notifies the other party so they can open `/caregiver-home` or `/my-patients`.
   - **On `Decline`**:
     - The status becomes `declined` and the other party sees screen `25 Request Declined` (`/request-declined`) with the option to try again.
3. **Granular permissions**:
   - The patient controls 5 permission keys (`PATCH /sharing/permissions`):
     1. `glucose_readings` (glucose readings)
     2. `bp_and_weight` (blood pressure and weight)
     3. `medication_data` (medications and adherence)
     4. `symptoms_and_meals` (symptoms and meals)
     5. `reports_and_ai` (reports and AI summaries)
   - Each key has one of three values: `Allowed`, `Ask first`, or `Not shared`.
   - There is also the `emergency_alerts_auto_share` switch (automatically sends emergency alerts to the Caregiver).

```mermaid
sequenceDiagram
    autonumber
    actor Req as Caregiver / Doctor
    participant App as Mobile App
    participant API as Backend API + ConsentGuard
    participant DB as PostgreSQL
    actor Pat as Patient

    Req->>App: Enter patient share_code (Screen 24)
    App->>API: POST /links/request { code }
    API->>DB: Find patient by share_code
    alt Code Not Found
        API-->>App: 404 { status: "invalid" }
    else Code Valid
        API->>DB: Insert link_requests (status: "pending")
        API->>DB: Insert notification for Patient
        API-->>App: 201 { status: "sent" }
        API-->>Pat: Push Notification: "New Access Request"
    end

    Pat->>App: Open Sharing Screen (Screen 21) -> Approve or Decline
    App->>API: POST /links/requests/{id}/respond { approve }
    alt approve == true
        API->>DB: Update link_requests = "approved" & Create patient_links
        API-->>Req: Push Notification -> Unlock Home / My Patients
    else approve == false
        API->>DB: Update link_requests = "declined"
        API-->>Req: Push Notification -> Show Request Declined (Screen 25)
    end
```

### Backend protection logic (`ConsentGuard Middleware`)
For any `GET /patients/{patientId}/...` request from a Caregiver or Doctor:
1. Is there a `patient_links` record with status `approved` and not revoked (`revoked_at IS NULL`)? If not → `403`.
2. Is the requested data category allowed in `permissions_json` (`Allowed`)? If `Not shared` or `Ask first` → `403`. (`Ask first` is treated as `Not shared` until the patient changes it to `Allowed`.)
3. If the request is a `POST / PUT / PATCH / DELETE` on **vitals, symptoms, meals, or activity** from a Caregiver or Doctor → **immediate `403 Forbidden`**.
4. **Doctor exception (project decision):** a linked Doctor (`approved`) may modify only two things: the **follow-up plan** (`PUT /patients/{id}/plan`) and the **patient's medications and doses** (`POST` and `PUT` on `/patients/{id}/medications`). A Caregiver cannot modify anything (`403`).
5. **Mandatory notification after any Doctor edit:** the change is written to `plan_change_log`, and a Push plus an in-app notification (`category = plan_updated` or `medication_updated`) is sent to the patient and to every linked Caregiver, with text such as *"Dr. {name} updated your follow-up plan"* or *"Dr. {name} changed the dose of {medication}"*. It appears in the notifications screen for both.

---

## 4. Vitals Logging and the Critical Alert Engine (Vitals & Alert Engine)

This is the most important logic cycle in the app (it covers screens `10, 12, 20, 27, 28, 30`).

### How do the fields adapt to the condition? (Dynamic Profiling)
- **Diabetes:** blood glucose (`mg/dL`) + timing (`Fasting`, `After meal`, `Bedtime`) + insulin doses (for Type 1).
- **Hypertension:** systolic/diastolic pressure (`mmHg`) + heart rate (`bpm`).
- **Heart Failure:** daily weight (`kg`) + blood pressure + heart rate + fluid intake.
- **Asthma:** peak expiratory flow (`PEF`) + rescue inhaler use.
- **COPD:** oxygen saturation (`SpO2 %`) + respiratory rate.

### Processing steps (Mobile and Backend)
1. The patient logs a reading (manually, one-tap quick button, voice, or BLE device sync from screen `12`).
2. The app sends `POST /vitals` (or `POST /devices/{id}/sync`).
3. The backend runs **data validation** to reject impossible numbers (for example glucose between 20 and 800, blood pressure between 40 and 300).
4. It saves the reading in `vital_readings`.
5. It reads the patient's limits from `follow_up_plans` (defaults are in table **4.1** below; the registered Doctor can change them from screen `30`).
6. **Threshold check:**
   - Reading within range → compute the status (`Optimal` or `In target`) and award points and Streak to the patient.
   - Reading crosses a **Warning** limit → create an `alerts` record with `severity = Warning` and send a notification to the patient, the linked Doctor, and (per the plan) the Caregiver. No full-screen alert.
   - Reading crosses a **Critical** limit → **fire the critical alert engine**:
     - Create an `alerts` record (`severity = Critical`).
     - Return a response that makes the app open screen `20 Critical Alert` (buttons: call Caregiver, call emergency `123`, or `I'm okay, dismiss`).
     - If `follow_up_plans.notify_caregiver = true` and `emergency_alerts_auto_share = true` → send Push + SMS to the linked Caregiver; it also appears in screen `27 Alerts`.
     - Notify the linked Doctor and set the patient's status in the Doctor's list (`/my-patients`) to `Needs attention`.

### 4.1 Default Alert Thresholds

> These numbers are **defaults** taken from recognized medical guidelines (ADA 2026, AHA, NICE/BTS, Mayo Clinic). The registered Doctor linked to the patient can review and change them for each patient from `PUT /patients/{id}/plan` (screen `30`). If a field in `follow_up_plans` is `NULL`, the backend uses the default from this table.

| Condition | Measurement | Warning | Critical | Editable field in `follow_up_plans` |
|---|---|---|---|---|
| **Diabetes** | Glucose `mg/dL` | `54–69` (level 1 hypoglycemia) | `< 54` (level 2 hypoglycemia) or `> 250` | `glucose_critical_low=54`, `glucose_low=70`, `glucose_high=250` |
| **Hypertension** | Blood pressure `mmHg` | `>= 140` systolic or `>= 90` diastolic | `>= 180` systolic or `>= 120` diastolic | `bp_systolic_high=180`, `bp_diastolic_high=120` |
| **Any patient who logs blood pressure (low BP)** | Blood pressure `mmHg` | `< 90` systolic or `< 60` diastolic | Escalates to Critical only if the patient reports fainting, confusion, severe dizziness, or weakness | `bp_systolic_low=90`, `bp_diastolic_low=60` |
| **Heart Failure** | Weight gain | Gain `>= 1 kg` within 24 hours or `>= 2.3 kg` within 7 days | Not Critical from weight alone; escalates only if accompanied by a severe symptom (shortness of breath or chest pain) from the symptoms screen | `hf_weight_gain_24h_kg=1.0`, `hf_weight_gain_7d_kg=2.3` |
| **Asthma** | `PEF` as a percentage of the patient's personal best | `50%` to below `80%` (yellow zone) | Below `50%` (red zone) | `pef_yellow_percent=80`, `pef_red_percent=50` |
| **COPD** | `SpO2 %` | None (accepted range is `88–92%`) | `< 88%` | `spo2_critical_low=88` |
| **Any other patient who logs oxygen (non-COPD)** | `SpO2 %` | `90–94%` | `< 90%` | `spo2_critical_low=90` |

**Important implementation notes:**
- **Glucose and TIR:** the default `Time In Range` window is `glucose_low` (70) to `tir_high` (180), and the target is `> 70%` of the time, with time below 70 under `4%` and time below 54 under `1%`. Readings between `181` and `250` show the status `Above target` only, **with no alert**.
- **High blood pressure:** the app asks the patient to re-measure after two minutes and asks about symptoms (chest pain, severe headache, vision changes), but the backend fires the alert immediately on the first reading because that is the safer choice.
- **Low blood pressure:** a low reading is usually harmless without symptoms, so the first alert is a Warning. When `POST /vitals` returns `follow_up_prompt: "low_bp_symptoms"`, the app asks: *"Are you dizzy, faint, confused, or very weak?"* If yes, the app calls `POST /symptoms` with `reading_id`, and the backend upgrades that alert to Critical.
- **Heart Failure:** the backend compares today's weight with the last recorded weight within 24 hours and with the weight 7 days earlier. The patient should weigh in at the same time every day (morning, after the bathroom, before eating).
- **Asthma:** the limits are relative, so `patient_profiles.pef_personal_best` is required. If it is not set yet, the backend **does not fire PEF alerts** and returns `needs_personal_best: true` so the app can ask the patient to measure twice a day for two weeks (the highest reading is saved as the `personal best`).
- **Alert routing** to the Doctor and the Caregiver works as described in section 4 (`Critical` opens screen `20`; `Warning` appears as a notification and in screen `27`).

**Medical references for the numbers:** ADA Standards of Care in Diabetes 2026 (Section 6) · AHA Blood Pressure Categories and AHA "Low Blood Pressure: When Blood Pressure Is Too Low" · NICE QS10 and BTS Oxygen Guideline (COPD `88–92%`) · Mayo Clinic (Hypoxemia: `95–100%` normal, `< 90%` low; Hypotension: `< 90/60`) · Cleveland Clinic / Healthwise (Peak Flow Zones) · AHA Heart Failure Symptom Tracker (weight gain) · AASM (sleep) · National Academies (water).

```mermaid
flowchart TD
    IN["10 Log Reading / 12 BLE Device Sync"] --> API["POST /vitals"]
    API --> VAL{"Valid Clinical Range?"}
    VAL -- No --> ERR["422 Validation Error"]
    VAL -- Yes --> SAVE["Save to vital_readings"]
    SAVE --> PLAN["Load Patient follow_up_plans\n(glucose, BP high/low, SpO2, PEF, weight limits)"]
    PLAN --> CRIT{"Threshold Breached?"}

    CRIT -- No --> OK["Status: Optimal / In target"]
    OK --> GAM["Award Points + Update Streak (19)"]
    GAM --> RES["201 Created -> Update Home & Charts"]

    CRIT -- Warning --> WARN["Insert alerts (severity: Warning)\nNotify Patient / Doctor / Caregiver"]
    WARN --> RES

    CRIT -- Critical --> AL["Insert alerts (severity: Critical)"]
    AL --> PAT_UI["Trigger 20 Critical Alert on Patient App\n(Call Caregiver / Call 123 / Dismiss)"]
    AL --> CG_CHK{"notify_caregiver AND\nemergency_alerts_auto_share?"}
    CG_CHK -- Yes --> CG_N["Push + SMS to Caregiver -> 27 Alerts"]
    CG_CHK -- No --> DOC_N["Notify Doctor -> 27 Alerts\n+ Flag 'Needs attention' (28)"]
    CG_N --> DOC_N
    DOC_N --> RES
```

> **Important note on `Dismiss`:** when the patient taps *"I'm okay, dismiss"* (`POST /alerts/{id}/dismiss`), the backend only records the acknowledgement time `patient_acknowledged_at` and **does not delete the alert**, so it stays visible to the Doctor and the Caregiver for review.

---

## 5. Medications, Adherence and Scheduled Jobs (Medications & Cron)

1. **Add a medication (`14 Add Medicine`)**: the app sends `POST /medications` (name, dose, form `pill/inhaler/injection`, repeat rule, times such as `["08:00", "21:00"]`, reminder on/off).
2. **Daily dose generation**: the backend creates `medication_logs` records for each scheduled time of the day with the initial status `scheduled`.
3. **Recording a dose (`13 Medications`)**: the patient taps `Take Now` (or logs an inhaler use) → `POST /medications/{id}/log` → the status becomes `taken` and the patient earns adherence points.
4. **Background job (Missed Dose Cron Worker, every 15 minutes)**:
   - Finds any `scheduled` dose whose grace period has passed (for example 60 minutes after `scheduled_at`).
   - Changes its status to `missed`.
   - Sends a `Reminder` to the patient and an alert to the Caregiver and the Doctor (`Missed medication: Metformin 8:00 AM`).
5. **Adherence percentage (`adherence_percent`)** = `(number of taken doses ÷ total doses due) × 100`.
6. **Doctor edits:** the linked Doctor can add a medication or change its dose and times (see section 7). After such an edit the backend regenerates future `medication_logs` for the new schedule and notifies the patient and the Caregiver.

```mermaid
stateDiagram-v2
    [*] --> scheduled: Cron / Daily Schedule Created
    scheduled --> taken: Patient taps "Take Now" (POST /medications/{id}/log)
    scheduled --> missed: Cron detects grace period expired
    taken --> [*]: Updates Adherence % & Awards Points
    missed --> [*]: Triggers Reminder + Caregiver/Doctor Alert
```

---

## 6. Other Daily Screens (Check-in, Symptoms, Lifestyle, Device Sync)

| Screen | App route | Endpoint | Backend logic |
|---|---|---|---|
| **Daily Check-in (11)** | `/checkin` | `POST /checkins` | Saves the overall feeling (`Good`, `Okay`, `Not well`) + the condition questions (section 6.1) + a note, once per day, and adds points and Streak. |
| **Device Sync (12)** | `/devices` | `GET /devices`, `POST /devices`, `POST /devices/{id}/sync` | Pairs the medical device, receives an array of readings, prevents duplicates using `(device_id, recorded_at)`, and passes every reading through the **alert engine**. |
| **Symptoms (15)** | `/symptoms` | `POST /symptoms`, `GET /symptoms` | Records the selected symptoms + severity (`Mild`, `Moderate`, `Severe`) + triggers. Severe symptoms (such as `Chest pain`) raise an immediate alert. With a `reading_id`, it can upgrade a related low-BP Warning to Critical. |
| **Meals & Activity (16)** | `/lifestyle` | `POST /lifestyle/meals`, `POST /lifestyle/activity` | Records meals and carbohydrates, water intake, sleep hours, and physical activity (type, duration, intensity). |

### 6.1 Daily Check-in questions by condition (shared question bank)

- Questions come from **one shared question bank**. Each question has an `applies_to` list of conditions, so a question that fits several conditions is asked **only once**, even if the patient has all of them.
- `GET /checkins/questions` returns the de-duplicated questions for the patient's conditions. Question texts are stored per language and returned in the language of `users.language`.
- A patient with a single condition gets 3 to 5 questions. All answers are `yes | no` unless noted otherwise.
- Answers are stored in `daily_checkins.answers_json` in this form: `[{ "question_id": "meds_taken", "answer": "yes" }]`.
- **A Red Flag answer** creates an `alert` with severity `Warning` and notifies the Doctor and the Caregiver (per `notify_caregiver`). If `feeling = Not well` together with any Red Flag, the alert is raised to `Critical`.

| `question_id` | Question | `applies_to` | Red Flag answer |
|---|---|---|---|
| `meds_taken` | Did you take all your scheduled medications today? | All conditions | `no` |
| `dm_hypo_symptoms` | Did you feel low-sugar symptoms (shaking, cold sweat, dizziness, sudden strong hunger)? | Diabetes | `yes` |
| `dm_thirst_urination` | Were you much thirstier than usual or urinating more often? | Diabetes | `yes` |
| `htn_dizzy_headache` | Do you have a severe headache or dizziness? | Hypertension | `yes` |
| `htn_chest_vision` | Did you have chest pain or pressure, or changes in your vision? | Hypertension | `yes` |
| `breath_worse` | Is your shortness of breath worse than usual? | Heart Failure, COPD, Asthma | `yes` |
| `night_breathing` | Did you wake up at night short of breath, or need extra pillows to sleep? | Heart Failure, Asthma | `yes` |
| `cough_wheeze` | Is your cough or wheezing worse than usual? | Asthma, COPD | `yes` |
| `hf_swelling` | Is there new or increased swelling in your legs, feet, or belly? | Heart Failure | `yes` |
| `as_rescue_use` | How many times did you use your rescue inhaler today? (`0` / `1-2` / `3+`) | Asthma | `3+` |
| `copd_sputum_change` | Did the color or amount of your sputum change? | COPD | `yes` |

Resulting question sets: Diabetes 3 · Hypertension 3 · Heart Failure 4 · COPD 4 · Asthma 5. A patient with all five conditions answers 11 unique questions, grouped in the app by condition.

### 6.2 Sleep and Water (Lifestyle Reference Targets)

- **No separate table:** `sleep_hours` is stored in `activity_logs` and `hydration_liters` in `meal_logs` (as in the ERD), and both are shown on the same screen `16`.
- **Fixed reference values for a normal adult:**
  - **Sleep:** target `7` hours or more per night (AASM recommendation); the normal range shown is `7–9` hours.
  - **Water:** the medical reference for total water (drinks + food) is `2.7` L for women and `3.7` L for men (National Academies), and about 20% of it comes from food. So the target for `hydration_liters` (drinks only) is **`2.2` L for women and `3.0` L for men**, based on `patient_profiles.gender`, and `2.6` L if gender is not specified.
  - The app shows progress as a bar (`value ÷ reference`).
- **Important exception:** if the Doctor sets `fluid_limit_liters` in the plan (especially for Heart Failure patients), it **overrides** the water reference and becomes the maximum shown.

---

## 7. Analytical Reports and the Doctor Follow-up Plan (Reports & Doctor Plan)

### Reports (`17 Reports`, `29 Patient Details`)
- The app requests `GET /patients/{id}/reports?range=daily|weekly|monthly`.
- The backend checks `ConsentGuard`, then computes:
  1. **Time-series chart points**, ordered by time.
  2. **Average (`average`), highest (`highest`), and lowest (`lowest`) values.**
  3. **Time In Range percentage (`TIR %`)**: the share of glucose readings between `glucose_low` and `tir_high` (default `70–180`) from the Doctor's plan; the target is `> 70%`.
  4. **Medication adherence percentage (`adherence_percent`).**
- **Export / share the report (`POST /patients/{id}/reports/export`)**: creates a PDF/JSON summary or notifies the Doctor to review the report.

### Doctor dashboard and follow-up plan (`28 My Patients`, `30 Follow-up Plan`)
- **`GET /doctor/patients?search=...`**: returns all patients who approved this Doctor and computes each patient's status automatically (`Stable`, or `Needs attention` if there is an unread critical alert or low adherence).
- **`PUT /patients/{id}/plan`**: **Doctor only.** Updates the alert thresholds (section 4.1), `checkin_required`, `notify_caregiver`, `fluid_limit_liters`, `plan_notes`, and the task list `follow_up_tasks`. It then writes the change to `plan_change_log` and sends a `Plan updated` notification to the patient and the Caregiver, so they can see that the Doctor changed the plan.
- **`POST /patients/{id}/medications` and `PUT /patients/{id}/medications/{medId}`**: **Doctor only**, to add a medication or change the dose and times. They update `last_modified_by` and `last_modified_at`, write to `plan_change_log` (value before and after), and send a `Medication updated` notification to the patient and the Caregiver. The patient can still manage their own medications with `POST /medications`.

---

## 8. AI Assistant (Non-Diagnostic, Screen 18)

> **Mandatory medical safety rule:** the AI assistant explains and summarizes the patient's **recorded data only**. It is strictly forbidden to diagnose a disease or to suggest changing a medication or dose.

```mermaid
flowchart LR
    U["Patient Prompt / 'Summarize my week' (18)"] --> API["POST /ai/chat (Patient Only)"]
    API --> CTX["Fetch Patient's Last 7-30 Days:\nVitals + Med Adherence + Symptoms + Plan"]
    CTX --> SYS["Inject Strict Non-Diagnostic System Prompt\n+ Computed Patterns"]
    SYS --> LLM["Call LLM Provider"]
    LLM --> GUARD["Safety Check + Attach Disclaimer:\n'Summaries and patterns only. Not medical advice.'"]
    GUARD --> SAVE["Save in ai_messages & Return"]
```

---

## 9. Points and Rewards System (Rewards & Gamification, Screen 19)

- **Points and Streak calculation:**
  - Logging a reading, a Check-in, or taking a medication dose adds points to the patient in `patient_profiles.points`.
  - **Streak:** increases daily if the patient records at least one activity during the day (in the patient's time zone), and resets to zero if a full day is missed.
- **Badges:** conditions are checked automatically after each activity (`7-Day Streak`, `Target Master`, `Check-in Pro`, `Activity Hero`).
- **Redeeming points (`POST /rewards/redeem`)**: runs inside a **Database Transaction** (`FOR UPDATE`) to verify the balance, deduct the points, and generate a voucher code for the partner.

---

## 10. Complete Database Design (Database ER Diagram)

```mermaid
erDiagram
    USERS ||--o| PATIENT_PROFILES : "has (if Patient)"
    USERS ||--o| CAREGIVER_PROFILES : "has (if Caregiver)"
    USERS ||--o| DOCTOR_PROFILES : "has (if Doctor)"

    PATIENT_PROFILES ||--o{ PATIENT_CONDITIONS : "tracks"
    PATIENT_PROFILES ||--o{ LINK_REQUESTS : "receives"
    USERS ||--o{ LINK_REQUESTS : "sends"

    PATIENT_PROFILES ||--o{ PATIENT_LINKS : "grants access"
    USERS ||--o{ PATIENT_LINKS : "linked to"

    PATIENT_PROFILES ||--o| FOLLOW_UP_PLANS : "governed by"
    DOCTOR_PROFILES ||--o{ FOLLOW_UP_PLANS : "manages"

    PATIENT_PROFILES ||--o{ VITAL_READINGS : "logs"
    VITAL_READINGS ||--o{ ALERTS : "triggers"

    PATIENT_PROFILES ||--o{ MEDICATIONS : "prescribed"
    MEDICATIONS ||--o{ MEDICATION_LOGS : "schedules"
    PATIENT_PROFILES ||--o{ PLAN_CHANGE_LOG : "audited in"
    DOCTOR_PROFILES ||--o{ PLAN_CHANGE_LOG : "makes"

    PATIENT_PROFILES ||--o{ DAILY_CHECKINS : "completes"
    PATIENT_PROFILES ||--o{ SYMPTOM_LOGS : "reports"
    PATIENT_PROFILES ||--o{ MEAL_LOGS : "records"
    PATIENT_PROFILES ||--o{ ACTIVITY_LOGS : "records"
    PATIENT_PROFILES ||--o{ CONNECTED_DEVICES : "pairs"

    USERS ||--o{ NOTIFICATIONS : "receives"
    PATIENT_PROFILES ||--o{ AI_MESSAGES : "chats"
    PATIENT_PROFILES ||--o{ USER_BADGES : "earns"
    BADGES ||--o{ USER_BADGES : "awarded in"
    PATIENT_PROFILES ||--o{ REWARD_REDEMPTIONS : "redeems"
    REWARD_OFFERS ||--o{ REWARD_REDEMPTIONS : "redeemed in"

    USERS {
        uuid id PK
        string email UK
        string password_hash
        string google_id
        enum role "Patient|Caregiver|Doctor"
        string full_name
        string phone
        string language
        timestamp created_at
    }

    PATIENT_PROFILES {
        uuid user_id PK,FK
        date dob
        string gender
        float height_cm
        float weight_kg
        string emergency_contact
        string share_code UK
        string diabetes_type
        int pef_personal_best "L/min, Asthma only"
        int points
        int streak_days
        boolean emergency_alerts_auto_share
    }

    PATIENT_CONDITIONS {
        uuid id PK
        uuid patient_id FK
        enum condition_name "Diabetes|Hypertension|Asthma|HeartFailure|COPD"
    }

    LINK_REQUESTS {
        uuid id PK
        uuid patient_id FK
        uuid requester_id FK
        enum requester_role "Caregiver|Doctor"
        enum status "pending|approved|declined"
        timestamp created_at
    }

    PATIENT_LINKS {
        uuid id PK
        uuid patient_id FK
        uuid linked_user_id FK
        enum linked_role "Caregiver|Doctor"
        jsonb permissions_json
        timestamp revoked_at
    }

    FOLLOW_UP_PLANS {
        uuid patient_id PK,FK
        uuid doctor_id FK
        int glucose_high
        int glucose_critical_low "default 54"
        int glucose_low "default 70"
        int tir_high "default 180"
        int bp_systolic_high "default 180"
        int bp_diastolic_high "default 120"
        int bp_systolic_low "default 90"
        int bp_diastolic_low "default 60"
        int spo2_critical_low "88 COPD / 90 others"
        int pef_yellow_percent "default 80"
        int pef_red_percent "default 50"
        float hf_weight_gain_24h_kg "default 1.0"
        float hf_weight_gain_7d_kg "default 2.3"
        float fluid_limit_liters "nullable"
        boolean checkin_required
        boolean notify_caregiver
        text plan_notes
        jsonb follow_up_tasks
        timestamp updated_at
    }

    VITAL_READINGS {
        uuid id PK
        uuid patient_id FK
        enum vital_type "glucose|bp|weight|spo2|pef|pulse|resp_rate"
        float value_primary
        float value_secondary
        string tag
        string note
        enum source "manual|voice|device_sync"
        string status
        timestamp recorded_at
    }

    MEDICATIONS {
        uuid id PK
        uuid patient_id FK
        string name
        string dose
        string form
        string repeat_rule
        jsonb times_json
        boolean reminder_enabled
        uuid last_modified_by FK
        timestamp last_modified_at
    }

    MEDICATION_LOGS {
        uuid id PK
        uuid medication_id FK
        uuid patient_id FK
        timestamp scheduled_at
        enum status "scheduled|taken|missed"
        timestamp taken_at
    }

    ALERTS {
        uuid id PK
        uuid patient_id FK
        uuid reading_id FK
        enum severity "Critical|Warning|Reminder"
        string title
        text detail
        timestamp patient_acknowledged_at
        timestamp created_at
    }

    NOTIFICATIONS {
        uuid id PK
        uuid user_id FK
        enum target_role "Patient|Caregiver|Doctor|All"
        string category
        string title
        text detail
        boolean is_read
        timestamp created_at
    }

    PLAN_CHANGE_LOG {
        uuid id PK
        uuid patient_id FK
        uuid doctor_id FK
        enum entity "plan|medication"
        uuid entity_id
        jsonb changes_json "before and after"
        timestamp created_at
    }

    CAREGIVER_PROFILES {
        uuid user_id PK,FK
        string relationship
        timestamp updated_at
    }

    DOCTOR_PROFILES {
        uuid user_id PK,FK
        string specialty_clinic
        string license_number "required"
        timestamp updated_at
    }

    DAILY_CHECKINS {
        uuid id PK
        uuid patient_id FK
        enum feeling "Good|Okay|Not well"
        jsonb answers_json
        text note
        date checkin_date
        timestamp created_at
    }

    SYMPTOM_LOGS {
        uuid id PK
        uuid patient_id FK
        jsonb symptoms_json
        enum severity "Mild|Moderate|Severe"
        text note
        timestamp recorded_at
    }

    MEAL_LOGS {
        uuid id PK
        uuid patient_id FK
        string meal_type
        text items
        string carbs
        float hydration_liters
        timestamp recorded_at
    }

    ACTIVITY_LOGS {
        uuid id PK
        uuid patient_id FK
        string activity_name
        int duration_min
        enum intensity "Low|Moderate|High"
        float sleep_hours
        timestamp recorded_at
    }

    CONNECTED_DEVICES {
        uuid id PK
        uuid patient_id FK
        string name
        string device_type
        boolean connected
        timestamp last_synced_at
    }

    AI_MESSAGES {
        uuid id PK
        uuid patient_id FK
        enum sender "user|assistant"
        text content
        timestamp created_at
    }

    BADGES {
        uuid id PK
        string code UK
        string title
        string subtitle
        jsonb criteria_json
    }

    USER_BADGES {
        uuid id PK
        uuid patient_id FK
        uuid badge_id FK
        timestamp earned_at
    }

    REWARD_OFFERS {
        uuid id PK
        string title
        string partner_name
        int points_cost
        boolean is_active
    }

    REWARD_REDEMPTIONS {
        uuid id PK
        uuid patient_id FK
        uuid offer_id FK
        int points_spent
        string voucher_code UK
        timestamp redeemed_at
    }
```

---


## 11. Required API Map for Developers

### A) Unified Error Format
Every backend error returns the same JSON structure with the appropriate HTTP status code (`400`, `401`, `403`, `404`, `409`, `422`, `500`):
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

### B) Pagination Standard
All list endpoints (`GET /vitals`, `GET /alerts`, `GET /notifications`, `GET /symptoms`, `GET /doctor/patients`, `GET /checkins`) support the query params:
`?page=1&limit=20` (maximum `limit=100`) and return:
```json
{
  "data": [],
  "meta": { "page": 1, "limit": 20, "total": 145, "has_next": true }
}
```

### C) Full API Endpoint Table

| Method | Path | Role | Request Body | Response | Errors |
|---|---|---|---|---|---|
| `POST` | `/auth/register` | Public | `{ full_name, email, password }` | `201 { user, access_token, refresh_token }` | `400`, `409` (Email exists), `422` |
| `POST` | `/auth/login` | Public | `{ email, password }` | `200 { user, access_token, refresh_token }` | `401` (Invalid credentials), `422` |
| `POST` | `/auth/google` | Public | `{ id_token }` | `200 { user, access_token, refresh_token }` | `401`, `422` |
| `POST` | `/auth/refresh` | Public | `{ refresh_token }` | `200 { access_token, refresh_token }` | `401` (Expired/revoked token) |
| `POST` | `/auth/logout` | Any Auth | `{ refresh_token }` | `200 { success: true }` | `401` |
| `POST` | `/auth/forgot-password` | Public | `{ email }` | `200 { message }` | `404`, `422` |
| `GET` | `/auth/me` | Any Auth | `-` | `200 { user, role, profile_complete, conditions, unread_count }` | `401` |
| `POST` | `/users/role` | Any Auth | `{ role: "Patient\|Caregiver\|Doctor" }` | `200 { role }` | `400`, `401`, `422` |
| `PUT` | `/patients/profile` | Patient | `{ full_name, dob, gender, height_cm, weight_kg, emergency_contact?, pef_personal_best? }` | `200 { profile, share_code }` | `401`, `403`, `422` |
| `PUT` | `/patients/conditions` | Patient | `{ conditions: [...], diabetes_type? }` | `200 { conditions, diabetes_type }` | `401`, `403`, `422` |
| `PUT` | `/caregivers/profile` | Caregiver | `{ full_name, phone, relationship }` | `200 { profile }` | `401`, `403`, `422` |
| `PUT` | `/doctors/profile` | Doctor | `{ full_name, phone, specialty_clinic, license_number }` (license number is required) | `200 { profile }` | `401`, `403`, `422` |
| `POST` | `/links/request` | Caregiver, Doctor | `{ code }` | `201 { status: "sent", request_id }` | `401`, `403`, `404` (Invalid code), `409` |
| `GET` | `/links/requests` | Patient | `-` | `200 { data: [LinkRequest] }` | `401`, `403` |
| `POST` | `/links/requests/{id}/respond` | Patient | `{ approve: true\|false }` | `200 { status: "approved\|declined" }` | `401`, `403`, `404` |
| `GET` | `/sharing/permissions` | Patient | `-` | `200 { share_code, emergency_alerts_auto_share, permissions, linked_users }` | `401`, `403` |
| `PATCH` | `/sharing/permissions` | Patient | `{ permissions?, emergency_alerts_auto_share? }` | `200 { permissions, emergency_alerts_auto_share }` | `401`, `403`, `422` |
| `DELETE` | `/links/{linkId}` | Patient | `-` | `200 { revoked: true }` | `401`, `403`, `404` |
| `GET` | `/vitals` | Patient, Linked* | Query: `?patient_id=&type=&page=&limit=` | `200 { data: [VitalReading], meta }` | `401`, `403` (ConsentGuard) |
| `POST` | `/vitals` | Patient | `{ vital_type, value_primary, value_secondary?, tag?, note?, source, recorded_at? }` | `201 { reading, status, alert_triggered?, follow_up_prompt?, needs_personal_best?, points_earned }` | `401`, `403`, `422` |
| `GET` | `/checkins` | Patient, Linked* | Query: `?patient_id=&page=&limit=` | `200 { data: [DailyCheckin], meta }` | `401`, `403` |
| `POST` | `/checkins` | Patient | `{ feeling, answers: [{ question_id, answer }], note? }` | `201 { checkin, points_earned }` | `401`, `403`, `422` |
| `GET` | `/checkins/questions` | Patient | `-` | `200 { data: [{ question_id, condition, text, options, red_flag_answer }] }` | `401`, `403` |
| `GET` | `/devices` | Patient | `-` | `200 { data: [ConnectedDevice] }` | `401`, `403` |
| `POST` | `/devices` | Patient | `{ name, device_type }` | `201 { device }` | `401`, `403`, `422` |
| `POST` | `/devices/{id}/sync` | Patient | `{ readings: [{ vital_type, value_primary, value_secondary?, recorded_at }] }` | `200 { synced_count, alerts_triggered }` | `401`, `403`, `404`, `422` |
| `GET` | `/medications` | Patient, Linked* | Query: `?patient_id=` | `200 { data: [Medication], adherence_percent }` | `401`, `403` |
| `POST` | `/medications` | Patient | `{ name, dose, form, repeat_rule, times_json, reminder_enabled }` | `201 { medication }` | `401`, `403`, `422` |
| `POST` | `/medications/{id}/log` | Patient | `{ scheduled_at?, status: "taken" }` | `200 { log, adherence_percent, points_earned }` | `401`, `403`, `404` |
| `GET` | `/symptoms` | Patient, Linked* | Query: `?patient_id=&page=&limit=` | `200 { data: [SymptomLog], meta }` | `401`, `403` |
| `POST` | `/symptoms` | Patient | `{ symptoms: [...], severity, note?, reading_id? }` | `201 { symptom_log, alert_triggered? }` | `401`, `403`, `422` |
| `POST` | `/lifestyle/meals` | Patient | `{ meal_type, items, carbs?, hydration_liters? }` | `201 { meal_log }` | `401`, `403`, `422` |
| `POST` | `/lifestyle/activity` | Patient | `{ activity_name, duration_min, intensity, sleep_hours? }` | `201 { activity_log }` | `401`, `403`, `422` |
| `GET` | `/alerts` | All Auth | Query: `?patient_id=&severity=&page=&limit=` | `200 { data: [Alert], meta }` | `401`, `403` |
| `POST` | `/alerts/{id}/dismiss` | Patient | `-` | `200 { acknowledged_at }` | `401`, `403`, `404` |
| `GET` | `/notifications` | All Auth | Query: `?page=&limit=` | `200 { data: [Notification], unread_count, meta }` | `401` |
| `POST` | `/notifications/read-all` | All Auth | `-` | `200 { updated_count }` | `401` |
| `GET` | `/patients/{id}/reports` | Patient, Linked* | Query: `?range=daily\|weekly\|monthly` | `200 { series, average, highest, lowest, tir_percent, adherence_percent }` | `401`, `403`, `404` |
| `POST` | `/patients/{id}/reports/export` | Patient, Linked* | `{ range, format: "pdf\|json" }` | `200 { download_url }` | `401`, `403`, `404` |
| `GET` | `/doctor/patients` | Doctor | Query: `?search=&page=&limit=` | `200 { data: [{ id, name, age, conditions, status }], meta }` | `401`, `403` |
| `GET` | `/patients/{id}/plan` | Patient, Linked* | `-` | `200 { thresholds, checkin_required, notify_caregiver, fluid_limit_liters, plan_notes, follow_up_tasks, updated_at }` | `401`, `403`, `404` |
| `PUT` | `/patients/{id}/plan` | Doctor Only | `{ thresholds?, checkin_required?, notify_caregiver?, fluid_limit_liters?, plan_notes?, follow_up_tasks? }` (`thresholds` = the fields in section 4.1) | `200 { plan }` | `401`, `403`, `404`, `422` |
| `POST` | `/patients/{id}/medications` | Doctor Only | `{ name, dose, form, repeat_rule, times_json, reminder_enabled }` | `201 { medication }` + notification to the patient and the Caregiver | `401`, `403`, `404`, `422` |
| `PUT` | `/patients/{id}/medications/{medId}` | Doctor Only | `{ dose?, form?, repeat_rule?, times_json?, reminder_enabled? }` | `200 { medication, change_log_id }` + notification to the patient and the Caregiver | `401`, `403`, `404`, `422` |
| `POST` | `/ai/chat` | Patient Only | `{ message }` | `200 { reply, disclaimer }` | `401`, `403`, `429` |
| `GET` | `/rewards` | Patient Only | `-` | `200 { points, streak_days, badges, offers }` | `401`, `403` |
| `POST` | `/rewards/redeem` | Patient Only | `{ offer_id }` | `200 { voucher_code, remaining_points }` | `401`, `403`, `404`, `409` (Insufficient points) |

> **Note:** `Linked*` means a `Caregiver` or `Doctor` who passes `ConsentGuard` (an `approved` link exists and the data category is `Allowed` in `permissions_json`).

---



## 12. Pre-Integration Checklist (Mobile ↔ Backend)
- [ ] **Unify field names:** make sure the JSON keys match the Flutter models in [lib/data/app_state.dart](../lib/data/app_state.dart) and [lib/caregiver/models/models.dart](../lib/caregiver/models/models.dart).
- [ ] **Remove mock data:** replace `AppState` and `mock_data.dart` with HTTP calls (`dio`/`http`) and store the token in `flutter_secure_storage`.
- [x] **Condition thresholds:** defined in section 4.1 (including low blood pressure). The registered Doctor can adjust them per patient from screen `30`.
- [ ] **RBAC tests:** any write by a `Caregiver` on any data, or by a `Doctor` on vitals, symptoms, meals, or activity, returns `403 Forbidden`.
- [ ] **Doctor edit tests:** editing the plan or a dose by a linked Doctor works, is recorded in `plan_change_log`, and sends a notification to the patient and the Caregiver. The same edit by an unlinked Doctor, or after `revoked_at`, returns `403`.
- [ ] **Low-BP escalation test:** a reading below `90/60` creates a Warning; a follow-up `POST /symptoms` with `reading_id` and a fainting/confusion symptom upgrades it to Critical.
- [ ] **Check-in de-duplication test:** a patient with Hypertension + Heart Failure + COPD receives each shared question (`meds_taken`, `breath_worse`) only once.

---

## 13. Decisions Summary

### 13.1 Decisions made
1. **Doctor edits:** the Doctor changes the follow-up plan and the medications and doses of every linked patient, and after any edit the patient and the Caregiver are notified that the Doctor made the change (sections 3 and 7).
2. **Doctor license number (`license_number`):** required.
3. **Disease alert thresholds:** defined from medical sources in section 4.1, including low blood pressure, and adjustable per patient by the registered Doctor.
4. **Check-in questions:** a shared question bank in section 6.1; shared questions are asked once and answers are stored with a fixed `question_id`.
5. **Sleep and water:** they stay on the same screen and in the same tables (`activity_logs` and `meal_logs`) with fixed reference values (section 6.2).
6. **`"Ask first"` permission:** treated as `Not shared` (`403`) until the patient changes it to `Allowed`.
7. **Language:** this document is in English; check-in question texts are stored per language and returned according to `users.language`.

### 13.2 Remaining open points
None at this time.
