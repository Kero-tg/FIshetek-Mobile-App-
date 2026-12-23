# FiS7etk (CuraPulse) — Mobile App (Phase 2)

A Flutter UI implementation of the **FiS7etk / CuraPulse** chronic disease monitoring & management app (Patient, Caregiver, and Doctor flows) using local mock data and the **Vital Sanctuary** design system (`#2E8B75`, `#F4FAF6`).

## Project Structure (`lib/`)

```text
lib/
├── main.dart                     # App entry point
├── routes/
│   └── app_routes.dart           # Centralized named routes (38 routes)
├── theme/
│   └── app_theme.dart            # Unified Vital Sanctuary ColorScheme, TextTheme & ThemeData
├── data/
│   └── app_state.dart            # In-memory mock state & dummy data for Patient/Doctor
├── screens/
│   ├── auth/                     # Splash, Onboarding, Login, Register, Role Selection
│   ├── patient/                  # Patient profile, home, vitals, tracking, reports, AI, rewards, alerts, sharing, settings
│   └── doctor/                   # Doctor profile, link requests, patient list, thresholds, alerts, settings
└── caregiver/
    ├── data/mock_data.dart       # Caregiver mock patients & alerts
    ├── models/models.dart        # Dart models (PatientProfile, AlertItem, etc.)
    ├── screens/                  # Caregiver home, patients, details, link patient, alerts, declined
    ├── theme/caregiver_theme.dart# Caregiver tokens mapped to unified AppColors & appTheme()
    └── widgets/                  # Reusable cards, common widgets, glucose chart
```

## How to Run

1. Make sure Flutter SDK is installed (`flutter --version`).
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run on an emulator or physical device:
   ```bash
   flutter run
   ```
4. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```

## Features & Polish
- **38 Named Routes / 36 Unique Screens** across Patient, Caregiver, and Doctor roles.
- **Vital Sanctuary Design System** with **Light & Dark Theme** toggle in Profile Settings (`appTheme()` & `appDarkTheme()`).
- **Custom App Icon & Branded Assets** registered in `pubspec.yaml` (`assets/images/`).
- **100% Mock Data** in Dart (`lib/data/app_state.dart`, `lib/caregiver/data/mock_data.dart`).

## Screenshots

| Patient Home | Caregiver Home | Doctor Patients | AI Assistant |
|---|---|---|---|
| ![Patient Home](docs/screenshots/09_patient_home.png) | ![Caregiver Home](docs/screenshots/26_caregiver_home.png) | ![Doctor Patients](docs/screenshots/32_doctor_my_patients.png) | ![AI Assistant](docs/screenshots/18_ai.png) |

> **Note (Phase 2 Scope):** No backend, REST APIs, or external databases are used. All data is local mock data in Dart.

## Documentation

- [Phase 2 Documentation (Markdown)](docs/Group_E_Phase2_Documentation.md)
- [Phase 2 Report (DOCX)](docs/Group_E_Phase2.docx)
- [UI Screenshots](docs/screenshots/)
