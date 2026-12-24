# FiS7etk — Chronic Disease Monitoring & Management App (Full-Stack)

A full-stack chronic disease monitoring and self-management platform built with **Flutter (Mobile)** and **Node.js ESM + Express + PostgreSQL (REST API & Workers)**. FiS7etk supports **Diabetes (Type 1 & Type 2)**, **Hypertension**, **Asthma**, **Heart Failure**, and **COPD**, connecting **Patients**, **Caregivers**, and **Doctors** through a strict consent-based workflow and the **Vital Sanctuary** design system (`#2E8B75`, `#F4FAF6`).

- **Course:** Professional Training in Mobile Apps — Group E (Final Submission)
- **Repository:** https://github.com/Kero-tg/FIshetek-Mobile-App-

---

## Key Features

- **3 Role-Specific Flows (38 Named Routes / 36 Unique Screens + Email OTP Screen):**
  - **Patient:** Dynamic disease profiling, blood glucose / BP / weight / SpO2 / PEF / pulse / respiratory rate logging, BLE device sync payload deduplication, daily check-in (11 multilingual condition-specific questions), medication schedules & adherence tracking, symptom & lifestyle logging, clinical reports (Time-in-Range / PDF & JSON export), non-diagnostic AI assistant, rewards & streak badges, critical alert SOS screen, and granular sharing/consent controls.
  - **Caregiver:** Share-code patient linking, read-only patient overview & glucose trend chart, alerts feed, and automatic critical emergency notifications.
  - **Doctor:** License-verified profile setup, patient search with automated `"Needs attention"` status flags, clinical follow-up plan & personalized threshold customization, medication management with immutable `plan_change_log` auditing, and alerts monitoring.
- **Consent-First RBAC & Security:**
  - Server-side `ConsentGuard` enforces active links, strictly treats `"Ask first"` as `"Not shared"` (`403 CONSENT_DENIED`), keeps Caregivers read-only, and restricts Doctor writes exclusively to follow-up plans and medications.
  - Email/Password authentication with **6-digit Email OTP verification** on registration & login, **Google Sign-In**, **JWT access/refresh token rotation**, `helmet`, `cors`, rate limiting, and `zod` input validation with unified error envelopes.
- **Clinical Alert Engine & Background Workers:**
  - Dynamic threshold resolution with `NULL` fallback (`clinicalDefaults.js`), COPD-specific SpO2 rules, Asthma PEF personal-best baselines, Heart Failure 24h/7d weight-gain watch, and symptom-driven escalation.
  - `node-cron` jobs: `dailyScheduleWorker`, `missedDoseWorker` (60-minute grace window), and `dailyStreakWorker` (timezone-aware).
- **Non-Diagnostic AI Assistant:**
  - Aggregates recent vitals, adherence, check-ins, symptoms, and doctor plan targets. Uses `@google/genai` (with `mock` / contextual fallback mode) plus English & Arabic pre/post safety filtering and mandatory disclaimers.
- **Vital Sanctuary Design System:**
  - Unified Light & Dark theme toggle (`appTheme()` & `appDarkTheme()`), branded assets (`assets/images/`), and responsive mobile layouts.

---

## Tech Stack & Packages

### Mobile (`pubspec.yaml`)
- **Flutter / Dart SDK:** `^3.13.5`
- `http: ^1.3.0` — REST API client with automatic single-flight token refresh
- `flutter_secure_storage: ^9.2.4` — Encrypted token persistence (with in-memory test fallback)
- `google_sign_in: ^7.2.0` — Platform-aware Google Sign-In
- `cupertino_icons: ^1.0.8` — Iconography
- `flutter_lints: ^6.0.0` — Static analysis rules

### Backend (`backend/package.json`)
- **Runtime:** Node.js `>=20.11.0` (ESM `"type": "module"`)
- `express: ^4.21.2`, `cors: ^2.8.5`, `helmet: ^8.0.0`, `express-rate-limit: ^7.5.0`, `pino: ^9.6.0`, `pino-http: ^10.4.0`
- `pg: ^8.13.3` — PostgreSQL 15+ connection pool & transactions (**30 tables across 8 SQL migrations**)
- `zod: ^3.24.2` — Request & environment validation
- `bcryptjs: ^2.4.3`, `jsonwebtoken: ^9.0.2`, `google-auth-library: ^9.15.1`, `nodemailer: ^10.6.8`
- `@google/genai: ^3.12.0`, `node-cron: ^3.0.3`, `pdfkit: ^0.16.0`, `dotenv: ^16.4.7`
- **Testing & Lint:** `vitest: ^3.0.5`, `supertest: ^7.0.0`, `eslint: ^9.20.0`

---

## Project Structure

```text
Enhanced 2/
├── lib/
│   ├── main.dart                     # App entry point (ThemeMode & routes)
│   ├── routes/app_routes.dart        # Centralized named routes (38 routes)
│   ├── theme/app_theme.dart          # Vital Sanctuary Light & Dark themes
│   ├── data/
│   │   ├── app_state.dart            # Central ChangeNotifier state
│   │   └── app_state_api.dart        # Live API synchronization & hydration
│   ├── services/                     # ApiClient, TokenStorage, ApiMappers, Auth/Patient/Links/Doctor/Google APIs
│   ├── widgets/                      # ApiFeedback & platform-specific GoogleSignInButton
│   ├── screens/
│   │   ├── auth/                     # Splash, Onboarding, Login, Register, Email OTP, Role Selection
│   │   ├── patient/                  # Profile, Conditions, Home, Vitals, Tracking, Reports, AI, Rewards, Alerts, Sharing, Settings
│   │   └── doctor/                   # Profile, Request Access, My Patients, Patient Details, Thresholds, Alerts, Settings
│   └── caregiver/                    # Caregiver shells, screens, models, theme, widgets
├── backend/
│   ├── .env.example                  # Environment variable template (NO secrets committed)
│   ├── src/
│   │   ├── app.js / server.js / routes.js
│   │   ├── config/                   # Zod env config & clinicalDefaults.js
│   │   ├── constants/                # Enums, error codes, 11-question check-in bank
│   │   ├── db/                       # pg Pool, transaction helper, 8 SQL migrations, seed.js
│   │   ├── middleware/               # authGuard, roleGuard, consentGuard, validate, rateLimiter, errorHandler
│   │   ├── jobs/                     # dailyScheduleWorker, missedDoseWorker, dailyStreakWorker
│   │   └── modules/                  # 16 domain modules (auth, users, profiles, links, vitals, devices, alerts, notifications, medications, checkins, symptoms, lifestyle, doctor, reports, ai, rewards)
│   └── tests/                        # Unit, integration, and PostgreSQL db-integration test suites
├── test/                             # Flutter unit & widget tests
└── docs/
    ├── GroupE_Final_Report.pdf       # Complete Final Report (Sections 1.1–1.4)
    ├── GroupE_Final_Report.md        # Markdown source of the Final Report
    ├── Group_E_Phase2_Documentation.md
    ├── backend/                      # Schema, API contract, business logic & task split docs
    └── screenshots/                  # 36 app screenshots
```

---

## Screenshots

| Patient Home | Caregiver Home | Doctor Patients | AI Assistant |
|---|---|---|---|
| ![Patient Home](docs/screenshots/09_patient_home.png) | ![Caregiver Home](docs/screenshots/26_caregiver_home.png) | ![Doctor Patients](docs/screenshots/32_doctor_my_patients.png) | ![AI Assistant](docs/screenshots/18_ai.png) |

| Blood Glucose | Medications | Sharing & Permissions | Follow-up Thresholds |
|---|---|---|---|
| ![Glucose](docs/screenshots/10_glucose.png) | ![Medications](docs/screenshots/13_medications.png) | ![Sharing](docs/screenshots/21_sharing.png) | ![Threshold](docs/screenshots/34_doctor_threshold.png) |

---

## How to Run

### 1. Backend API (`backend/`)

> Ensure **Node.js >= 20.11** and **PostgreSQL 15+** are installed.

```bash
cd backend
cp .env.example .env       # Configure DATABASE_URL, JWT secrets, and optional SMTP / Google / LLM keys
npm install
npm run db:migrate         # Applies 8 SQL migrations (30 tables)
npm run db:seed            # Seeds check-in questions, badges, and reward offers
npm run dev                # Starts API on http://localhost:3000 (/health, /api/v1)
```

Verify the server:
```bash
curl http://localhost:3000/health
```

> **Security:** Never commit `backend/.env`, SMTP passwords, Google OAuth secrets, or API keys to GitHub. Only `backend/.env.example` belongs in the repository.

### 2. Flutter Mobile App (repo root)

```bash
flutter pub get

# Android emulator (auto-uses http://10.0.2.2:3000/api/v1)
flutter run

# Web / iOS simulator / Desktop (auto-uses http://localhost:3000/api/v1)
# Or point to a custom/deployed backend URL:
flutter run --dart-define=API_BASE_URL=http://<YOUR_HOST>:3000/api/v1
```

---

## Testing & Linting

```bash
# Backend
cd backend
npm run lint               # ESLint (src + tests)
npm test                   # Vitest unit & integration tests (13 files, 57 tests)
npm run test:db            # Live PostgreSQL integration suites (requires TEST_DATABASE_URL)

# Flutter (from repo root)
flutter analyze            # Static analysis
flutter test               # Unit & widget tests (5 files, 13 tests)
```

---

## Documentation

- [Final Report (PDF)](docs/GroupE_Final_Report.pdf)
- [Final Presentation (PPTX — 14 Slides)](docs/GroupE_Final_Presentation.pptx)
- [Final Report (Markdown)](docs/GroupE_Final_Report.md)
- [Complete System Workflow (EN)](COMPLETE_SYSTEM_WORKFLOW_EN.md)
- [Backend Documentation](docs/backend/README.md) — [Schema](docs/backend/01_DATABASE_SCHEMA.md) · [API Contract](docs/backend/02_API_CONTRACT.md) · [Business Logic](docs/backend/03_BUSINESS_LOGIC_AND_ENGINES.md) · [Team Split](docs/backend/04_TASKS_AND_TEAM_SPLIT.md)
- [Phase 2 Documentation](docs/Group_E_Phase2_Documentation.md)
- [UI Screenshots](docs/screenshots/)
