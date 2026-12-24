# FiS7etk — Final Project Report (Group E)

- **Course:** Professional Training in Mobile Apps
- **Group:** Group E
- **GitHub Repository:** https://github.com/Kero-tg/FIshetek-Mobile-App-
- **Delivered Branch:** `Final-Edits` (merged `origin/app` + `origin/backend`)
- **Formatted PDF:** [`GroupE_Final_Report.pdf`](./GroupE_Final_Report.pdf)

## Team Members & IDs

| Team Member | ID | Role |
|---|---|---|
| Sara Emad Farid Tadros | 241008802 | Auth & Onboarding (Sc. 1–4) + auth API |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 | Role & Patient Setup (Sc. 5–8) + users/profiles API |
| Marina Medhat Fathy Malaty | 242008536 | Patient Home & Vitals (Sc. 9–12) + vitals/checkins/devices API |
| Omnia Safwat Mohamed Sherif | 242008502 | Meds, Symptoms & Lifestyle (Sc. 13–16) + meds/crons API |
| Rana Mohamed Ahmed Fouad Ibrahim | 241008596 | Reports, AI, Rewards & SOS (Sc. 17–20) + reports/ai/rewards API |
| Kirollos George Ayad Rashed | 241008905 | Consent & Link (Sc. 21–24) + Database, ConsentGuard & links API |
| Kerolous Emad Atef Azmy | 241008584 | Caregiver Flow (Sc. 25–28) + notifications & CG feed API |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 | Doctor Entry & Patients (Sc. 29–32) + doctor list API |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 | Doctor Plan & Thresholds (Sc. 33–36) + plan/alertEngine API |

## 1.1 Phases 1 & 2 (Updated)
- Chronic disease monitoring app supporting **Diabetes (Type 1 & 2)**, **Hypertension**, **Asthma**, **Heart Failure**, and **COPD**.
- **38 named routes / 36 unique Flutter screens** plus dedicated `EmailOtpScreen` under the **Vital Sanctuary** design system (Light & Dark themes).
- Full-stack upgrade replacing Phase 2 mock data with a **Node.js ESM + Express + PostgreSQL REST API** (`backend/`) and live Flutter API integration (`lib/services/`, `lib/data/app_state_api.dart`).

## 1.2 Backend & Data Design
- **Stack:** Node.js ESM, Express 4, PostgreSQL 15+ (`pg`), Zod, JWT rotation, `nodemailer` SMTP OTP, `google-auth-library`, `node-cron`, `pdfkit`, `@google/genai`.
- **Schema:** **30 tables** across **8 SQL migrations** (`001`–`008`) and **14 ENUMs**.
- **API:** **16 domain modules + health = 60 REST routes** under `/api/v1`.
- See detailed specs in [`docs/backend/`](./backend/README.md).

## 1.3 Features Implementation (Summary)

| Code | Feature | Status | Backend API | Screenshot |
|---|---|---|---|---|
| 01 | Splash & Session Restore | Implemented | `GET /auth/me` | [`01_splash.png`](./screenshots/01_splash.png) |
| 02 | Onboarding Walkthrough | Implemented | `— (Client Flow)` | [`02_onboarding.png`](./screenshots/02_onboarding.png) |
| 03 | Login (Email + OTP + Google) | Implemented | `POST /auth/login, /login/verify-otp, /google` | [`03_login.png`](./screenshots/03_login.png) |
| 04 | Register (Email Verification) | Implemented | `POST /auth/register, /register/verify-otp` | [`04_register.png`](./screenshots/04_register.png) |
| 05 | Role Selection | Implemented | `POST /users/role` | [`05_role.png`](./screenshots/05_role.png) |
| 06 | Patient Profile Setup | Implemented | `PUT /patients/profile` | [`06_patient_profile.png`](./screenshots/06_patient_profile.png) |
| 07 | Condition Selection | Implemented | `PUT /patients/conditions` | [`07_conditions.png`](./screenshots/07_conditions.png) |
| 08 | Diabetes Type Setup | Implemented | `PUT /patients/conditions` | [`08_diabetes.png`](./screenshots/08_diabetes.png) |
| 09 | Patient Home Dashboard | Implemented | `GET /vitals, /medications, /alerts` | [`09_patient_home.png`](./screenshots/09_patient_home.png) |
| 10 | Log Reading (All Vitals) | Implemented | `POST /vitals, GET /vitals` | [`10_glucose.png`](./screenshots/10_glucose.png) |
| 11 | Daily Check-in | Implemented | `GET /checkins/questions, POST /checkins` | [`11_checkin.png`](./screenshots/11_checkin.png) |
| 12 | Connected Devices Sync | Implemented | `GET/POST /devices, POST /devices/:id/sync` | [`12_devices.png`](./screenshots/12_devices.png) |
| 13 | Medications Management | Implemented | `GET /medications, POST /:id/log, DELETE /:id` | [`13_medications.png`](./screenshots/13_medications.png) |
| 14 | Add Medication | Implemented | `POST /medications` | [`14_add_medication.png`](./screenshots/14_add_medication.png) |
| 15 | Symptoms Logging | Implemented | `GET /symptoms, POST /symptoms` | [`15_symptoms.png`](./screenshots/15_symptoms.png) |
| 16 | Meals, Hydration & Activity | Implemented | `GET /lifestyle, POST /meals, POST /activity` | [`16_lifestyle.png`](./screenshots/16_lifestyle.png) |
| 17 | Health Reports & Export | Implemented | `GET /patients/:id/reports, POST /export, GET /exports/:tok` | [`17_reports.png`](./screenshots/17_reports.png) |
| 18 | Non-Diagnostic AI Assistant | Implemented | `POST /ai/chat, GET /ai/history` | [`18_ai.png`](./screenshots/18_ai.png) |
| 19 | Rewards, Streaks & Badges | Implemented | `GET /rewards, POST /rewards/redeem` | [`19_rewards.png`](./screenshots/19_rewards.png) |
| 20 | Critical Alert / SOS | Implemented | `GET /alerts, POST /alerts/:id/dismiss` | [`20_patient_alerts.png`](./screenshots/20_patient_alerts.png) |
| 21 | Sharing & Consent Controls | Implemented | `GET /links/requests, /respond, /sharing/permissions, DELETE /links/:id` | [`21_sharing.png`](./screenshots/21_sharing.png) |
| 22 | Profile & Settings | Implemented | `PATCH /users/preferences, POST /auth/logout` | [`22_patient_settings.png`](./screenshots/22_patient_settings.png) |
| 23C | Caregiver Profile Setup | Implemented | `PUT /caregivers/profile` | [`23_caregiver_profile.png`](./screenshots/23_caregiver_profile.png) |
| 24C | Link to Patient | Implemented | `POST /links/request` | [`24_caregiver_link.png`](./screenshots/24_caregiver_link.png) |
| 25 | Request Declined State | Implemented | `POST /links/request (retry allowed)` | [`25_request_declined.png`](./screenshots/25_request_declined.png) |
| 26 | Caregiver Home | Implemented | `GET /caregiver/patients, GET /alerts` | [`26_caregiver_home.png`](./screenshots/26_caregiver_home.png) |
| 27C | Caregiver Alerts Feed | Implemented | `GET /alerts` | [`27_caregiver_alerts.png`](./screenshots/27_caregiver_alerts.png) |
| Ext1 | Caregiver Patients List | Implemented | `GET /caregiver/patients` | [`28_caregiver_patients.png`](./screenshots/28_caregiver_patients.png) |
| Ext2 | Caregiver Patient Details | Implemented | `GET /patients/:id/reports, /plan` | [`29_caregiver_patient_details.png`](./screenshots/29_caregiver_patient_details.png) |
| 23D | Doctor Profile Setup | Implemented | `PUT /doctors/profile` | [`30_doctor_profile.png`](./screenshots/30_doctor_profile.png) |
| 24D | Doctor Request Access | Implemented | `POST /links/request` | [`31_doctor_request.png`](./screenshots/31_doctor_request.png) |
| 28 | Doctor My Patients | Implemented | `GET /doctor/patients` | [`32_doctor_my_patients.png`](./screenshots/32_doctor_my_patients.png) |
| 29 | Doctor Patient Details | Implemented | `GET /vitals, /medications, /reports` | [`33_doctor_patient_details.png`](./screenshots/33_doctor_patient_details.png) |
| 30 | Follow-up Plan & Thresholds | Implemented | `GET/PUT /patients/:id/plan, POST/PUT /medications` | [`34_doctor_threshold.png`](./screenshots/34_doctor_threshold.png) |
| 27D | Doctor Alerts Feed | Implemented | `GET /alerts` | [`35_doctor_alerts.png`](./screenshots/35_doctor_alerts.png) |
| 22D | Doctor Profile & Settings | Implemented | `PATCH /users/preferences, POST /auth/logout` | [`36_doctor_settings.png`](./screenshots/36_doctor_settings.png) |

## 1.4 Testing, Challenges & Team

| Test Suite | Command | Result | Status |
|---|---|---|---|
| Backend ESLint | `npm run lint (eslint src tests)` | 0 errors, 0 warnings across src/ & tests/ | PASS |
| Backend Unit & Integration Suite | `npm test (vitest run tests/unit tests/integration)` | 13/13 test files passed — 57/57 tests passed (8.58s). Covers Auth/OTP, Roles, Zod validation, Clinical Defaults, Alert Engine, ConsentGuard, AI Safety, Migrations schema, Error Handler, Track A–D services, Route wiring & Health. | PASS |
| Backend Oversized Payload Edge Case | `POST /api/v1/auth/register (>1 MB JSON body)` | Fixed errorHandler.js to normalize entity.too.large / 413 to HTTP 413 BAD_REQUEST with user-safe message; added regression unit test. | PASS |
| Backend Malformed JSON Edge Case | `POST /api/v1/auth/login with '{bad json'` | Returns HTTP 400 BAD_REQUEST ('Malformed JSON request body') in unified error envelope. | PASS |
| Backend Auth & JWT Security | `GET /auth/me, /vitals, POST /ai/chat, /rewards/redeem (no/invalid JWT)` | Returns HTTP 401 UNAUTHORIZED; missing routes return HTTP 404 NOT_FOUND; Helmet CSP/HSTS/X-Content-Type-Options headers active. | PASS |
| Backend Zod Input Validation | `Invalid register/login/OTP payloads` | Returns HTTP 422 VALIDATION_ERROR with field-level details[] array and rate-limit headers (30 req/15m). | PASS |
| Flutter Unit & Widget Tests | `flutter test -r expanded (5 files)` | 13/13 tests passed (api_client_test, caregiver_routes_test, conditions_flow_test, email_otp_screen_test, widget_test). Fixed SplashScreen timer leak, tryRestoreSession() guard, and widget_test mock storage. | PASS |
| Flutter Static Analysis | `flutter analyze` | 0 errors. Info/warning items limited to SDK material.dart deprecation notice (Flutter v3.47+) and protected notifyListeners() lint in AppStateApi extension. | PASS (0 errors) |
| Secrets & Git Hygiene Check | `git grep secret patterns + ls-tree audit` | 0 leaked API keys, passwords, service-account JSONs, or .env files. Only backend/.env.example is committed. | PASS |
| Live PostgreSQL Integration Suites | `npm run test:db (3 suites)` | Covers RBAC/Consent matrix (BE-026), clinical edge cases (BE-027), and FOR UPDATE concurrency/cron tests (BE-028). Per team setup, PostgreSQL runs on a separate team machine; not re-executed on this local packaging machine. | TEAM DB (External) |

### Team Contributions

| Team Member | ID | Contributions |
|---|---|---|
| Sara Emad Farid Tadros | 241008802 | **Auth & Onboarding (Sc. 1–4) + auth API** — UI: SplashScreen (/), OnboardingScreen (/onboarding), LoginScreen (/login), RegisterScreen (/register) & EmailOtpScreen. Backend: auth module (POST /register, /register/verify-otp, /login, /login/verify-otp, /google, /refresh, /logout, /forgot-password, /reset-password, GET /me) + authGuard & JWT rotation. |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 | **Role & Patient Setup (Sc. 5–8) + users/profiles API** — UI: RoleSelectionScreen (/role), PatientProfileScreen (/profile), ConditionSelectionScreen (/conditions), DiabetesTypeScreen (/diabetes). Backend: POST /users/role, PUT /patients/profile (6-digit share_code), and PUT /patients/conditions. |
| Marina Medhat Fathy Malaty | 242008536 | **Patient Home & Vitals (Sc. 9–12) + vitals/checkins/devices API** — UI: PatientHomeScreen (/home), BloodGlucoseScreen (/glucose), DailyCheckInScreen (/checkin), ConnectedDevicesScreen (/devices). Backend: vitals (GET/POST /vitals), checkins (GET /checkins/questions, GET/POST /checkins), and devices (GET/POST /devices, POST /devices/:id/sync BLE dedup). |
| Omnia Safwat Mohamed Sherif | 242008502 | **Meds, Symptoms & Lifestyle (Sc. 13–16) + meds/crons API** — UI: MedicationManagementScreen (/medications), AddMedicationScreen (/add-medication), SymptomTrackingScreen (/symptoms), LifestyleTrackingScreen (/lifestyle). Backend: medications (GET/POST/DELETE, /:id/log), symptoms (GET/POST), lifestyle (GET, /meals, /activity) + dailyScheduleWorker & missedDoseWorker crons. |
| Rana Mohamed Ahmed Fouad Ibrahim | 241008596 | **Reports, AI, Rewards & SOS (Sc. 17–20) + reports/ai/rewards API** — UI: ReportsScreen (/reports), AiAssistantScreen (/ai), RewardsScreen (/rewards), AlertsScreen (/alerts, /critical-alerts). Backend: reports (TIR%, PDF/JSON export), ai (/ai/chat non-diagnostic EN/AR filter, /ai/history), rewards (/rewards, FOR UPDATE /redeem), and POST /alerts/:id/dismiss. |
| Kirollos George Ayad Rashed | 241008905 | **Consent & Link (Sc. 21–24) + Database, ConsentGuard & links API** — UI (Hardest 4 Screens): SharingPermissionsScreen (/sharing), ProfileSettingsScreen (/settings), CaregiverProfileScreen (/caregiver-profile), LinkPatientScreen (/caregiver-link). Backend & DB Owner: Built PostgreSQL database (30 tables, 8 SQL migrations 001–008, seed.js, pool.js, transaction.js), ConsentGuard RBAC, links module (/links/request, /requests, /respond, /sharing/permissions, DELETE /links/:linkId), PATCH /users/preferences, push-token & PUT /caregivers/profile. |
| Kerolous Emad Atef Azmy | 241008584 | **Caregiver Flow (Sc. 25–28) + notifications & CG feed API** — UI: CaregiverHomeShell (/caregiver-home), PatientsShell (/caregiver-patients), PatientDetailsScreen (/caregiver-patient), Caregiver AlertsScreen (/caregiver-alerts) + caregiver/widgets/*. Backend: GET /caregiver/patients, linked-scope GET /alerts, notifications (GET, /read-all) & notification dispatcher. |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 | **Doctor Entry & Patients (Sc. 29–32) + doctor list API** — UI: RequestDeclinedScreen (/request-declined), DoctorProfileScreen (/doctor-profile), DoctorRequestScreen (/doctor-request), MyPatientsScreen (/my-patients, /doctor-home). Backend: PUT /doctors/profile (license_number validation), declined-request retry flow & GET /doctor/patients triage list. |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 | **Doctor Plan & Thresholds (Sc. 33–36) + plan/alertEngine API** — UI: DoctorPatientScreen (/doctor-patient), AlertThresholdScreen (/threshold), DoctorAlertsScreen (/doctor-alerts), DoctorProfileSettingsScreen (/doctor-profile-settings) + app_routes.dart. Backend: GET/PUT /patients/:id/plan, POST/PUT /patients/:id/medications (plan_change_log audit), clinicalDefaults.js, alertEngine.service.js & live-mode cleanup (05714a6). |
