# FiS7etk — Final Project Report (Group E)

- **Course:** Professional Training in Mobile Apps
- **Group:** Group E
- **GitHub Repository:** https://github.com/Kero-tg/FIshetek-Mobile-App-
- **Delivered Branch:** `Final-Edits` (merged `origin/app` + `origin/backend`)
- **Formatted PDF:** [`GroupE_Final_Report.pdf`](./GroupE_Final_Report.pdf)

## Team Members & IDs

| Team Member | ID | Role |
|---|---|---|
| Kirollos George Ayad Rashed | 241008905 | Full-Stack Backend Lead & Core API + Screens 21–24 |
| Sara Emad Farid Tadros | 241008802 | Auth & Onboarding UI (Screens 1–4) |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 | Role & Patient Setup UI (Screens 5–8) |
| Marina Medhat Fathy Malaty | 242008536 | Patient Home & Vitals UI (Screens 9–12) |
| Omnia Safwat Mohamed Sherif | 242008502 | Meds, Symptoms & Lifestyle UI (Screens 13–16) |
| Rana Mohamed Ahmed Fouad Ibrahim | 241008596 | Reports, AI, Rewards & SOS UI (Screens 17–20) |
| Kerolous Emad Atef Azmy | 241008584 | Caregiver Flow & Widgets UI (Screens 25–28) |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 | Doctor Entry & Patients UI (Screens 29–32) |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 | Doctor Details, Routes & Cleanup (Screens 33–36) |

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
| Kirollos George Ayad Rashed | 241008905 | **Full-Stack Backend Lead & Core API + Screens 21–24** — Built the entire Node.js ESM + Express + PostgreSQL backend (16 modules, 60 routes, 30 tables across 8 SQL migrations, seed.js), auth/JWT/Email OTP/Google Sign-In, ConsentGuard RBAC, alertEngine.service.js, clinicalDefaults.js, cron workers (schedule, missed dose, streak), gamification (FOR UPDATE), PDF/JSON exports, @google/genai AI safety proxy, backend unit/integration/DB tests, Flutter API layer (lib/services/*, app_state.dart, app_state_api.dart), plus Screens 21–24 (SharingPermissionsScreen, ProfileSettingsScreen, CaregiverProfileScreen, LinkPatientScreen). |
| Sara Emad Farid Tadros | 241008802 | **Auth & Onboarding UI (Screens 1–4)** — SplashScreen (/), OnboardingScreen (/onboarding), LoginScreen (/login), and RegisterScreen (/register) UI layout and form validation in lib/screens/auth/screens.dart. |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 | **Role & Patient Setup UI (Screens 5–8)** — RoleSelectionScreen (/role), PatientProfileScreen (/profile), ConditionSelectionScreen (/conditions), and DiabetesTypeScreen (/diabetes) UI and conditional routing. |
| Marina Medhat Fathy Malaty | 242008536 | **Patient Home & Vitals UI (Screens 9–12)** — PatientHomeScreen (/home), BloodGlucoseScreen (/glucose), DailyCheckInScreen (/checkin), and ConnectedDevicesScreen (/devices) UI cards and input forms. |
| Omnia Safwat Mohamed Sherif | 242008502 | **Meds, Symptoms & Lifestyle UI (Screens 13–16)** — MedicationManagementScreen (/medications), AddMedicationScreen (/add-medication), SymptomTrackingScreen (/symptoms), and LifestyleTrackingScreen (/lifestyle) UI. |
| Rana Mohamed Ahmed Fouad Ibrahim | 241008596 | **Reports, AI, Rewards & SOS UI (Screens 17–20)** — ReportsScreen (/reports), AiAssistantScreen (/ai), RewardsScreen (/rewards), and Critical Alert / SOS AlertsScreen (/alerts, /critical-alerts) UI. |
| Kerolous Emad Atef Azmy | 241008584 | **Caregiver Flow & Widgets UI (Screens 25–28)** — CaregiverHomeShell (/caregiver-home), PatientsShell (/caregiver-patients), PatientDetailsScreen (/caregiver-patient), Caregiver AlertsScreen (/caregiver-alerts), and caregiver/widgets/*. |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 | **Doctor Entry & Patients UI (Screens 29–32)** — RequestDeclinedScreen (/request-declined), DoctorProfileScreen (/doctor-profile), DoctorRequestScreen (/doctor-request), and MyPatientsScreen (/my-patients, /doctor-home) UI. |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 | **Doctor Details, Routes & Cleanup (Screens 33–36)** — DoctorPatientScreen (/doctor-patient), AlertThresholdScreen (/threshold), DoctorAlertsScreen (/doctor-alerts), DoctorProfileSettingsScreen (/doctor-profile-settings), app_routes.dart, and live-mode mock fallback cleanup (commit 05714a6). |
