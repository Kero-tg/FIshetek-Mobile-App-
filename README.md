# FiS7etk (`fis7etk_mobile_app`)

> **Healthier every day** — A role-based chronic care & daily health management Flutter application built for **Patients**, **Caregivers**, and **Doctors**.

[![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart SDK](https://img.shields.io/badge/Dart-%5E3.13.5-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-0E6B5C)](#getting-started)
[![Version](https://img.shields.io/badge/Version-1.0.0%2B1-2F6B63)](#)

---

## Overview

**FiS7etk** is a multi-role mobile health application designed to help patients manage chronic conditions—especially diabetes and cardiovascular/metabolic care—while keeping caregivers and physicians connected with actionable alerts, shared records, and follow-up plans.

The current repository provides a complete interactive Flutter UI prototype with named navigation across **35+ routes**, role-specific workflows, custom Material 3 theming, and widget test coverage.

---

## Key Features

### 1. Onboarding & Role-Based Entry
- **Splash & Onboarding** (`/` → `/onboarding`): Branded splash screen transitioning into a 3-step introduction carousel.
- **Authentication & Role Selection** (`/login`, `/register`, `/role`): Sign-in/registration flows leading to tailored journeys for **Patient**, **Caregiver**, or **Doctor**.

### 2. Patient Experience
- **Guided Profile & Health Setup** (`/profile`, `/conditions`, `/diabetes`): Captures age, weight, height, chronic conditions (Diabetes, High blood pressure, Heart disease, High cholesterol, Kidney disease), and diabetes type (`Type 1`, `Type 2`, `Gestational`, `Prediabetes`).
- **Patient Home Dashboard** (`/home`): Daily progress tracker, quick-action grid, latest readings summary, and bottom navigation across Home, Tracking, Medication, Lifestyle, and Profile.
- **Blood Glucose Logging** (`/glucose`): Validated `20–600 mg/dL` input with meal/timing context (`Before meal`, `After meal`, `Fasting`, `Before bed`).
- **Daily Check-In** (`/checkin`): Interactive mood selector, energy level slider (`1–5`), and medication adherence toggle.
- **Medications & Devices** (`/medications`, `/add-medication`, `/devices`): Medication list/creation and Bluetooth device pairing toggles (Glucose Meter, Smartwatch).
- **Symptoms & Lifestyle** (`/symptoms`, `/lifestyle`): Multi-select symptom grid, physical activity slider (`0–120 min`), sleep duration, and meal quality tracking.
- **Reports, AI Assistant & Rewards** (`/reports`, `/ai`, `/rewards`): Custom-painted glucose trend chart with range filters (`7 days`, `30 days`, `3 months`), conversational Health Assistant UI, and streak/points rewards.
- **Alerts & Privacy Controls** (`/alerts`, `/critical-alerts`, `/sharing`, `/settings`): Filterable alert center (`All`, `Critical`, `Reminders`) and granular data-sharing permissions (`Glucose readings`, `Medication data`, `Reports`, `AI insights`).

### 3. Caregiver Experience
- **Caregiver Setup & Patient Linking** (`/caregiver-profile`, `/caregiver-link`): Profile creation and patient access requests via sharing codes.
- **Caregiver Dashboard & Monitoring** (`/caregiver-home`, `/caregiver-patient`, `/caregiver-alerts`, `/request-declined`): Linked patient list, latest glucose overview, weekly summary, and alert notifications.

### 4. Doctor Experience
- **Clinician Setup & Access Requests** (`/doctor-profile`, `/doctor-request`): Specialty and medical license onboarding plus patient sharing-code linking.
- **My Patients Directory** (`/my-patients`, `/doctor-home`): Searchable patient roster with status indicators (`Needs attention`, `Stable`), alerts tab, and clinician profile.
- **Patient Clinical View & Thresholds** (`/doctor-patient`, `/threshold`, `/doctor-alerts`, `/doctor-profile-settings`): Tabbed `Overview` / `History` / `Plan` workspace, follow-up plan management, and configurable glucose alert threshold (`150–400 mg/dL`).

---

## Project Structure

```text
lib/
├── main.dart                    # FiS7etkApp entry point and MaterialApp named routes
├── app_state.dart               # Singleton AppState for in-memory session & health data
├── theme.dart                   # AppColors palette and Material 3 appTheme()
├── screens.dart                 # Splash, Onboarding, Login, Register, RoleSelection
├── feature_screens.dart         # PatientProfile, ConditionSelection, DiabetesType
├── health_screens.dart          # PatientHome, BloodGlucose, DailyCheckIn
├── tracking_screens.dart        # ConnectedDevices, Medications, Symptoms, Lifestyle
├── patient_extra_screens.dart   # Reports, AiAssistant, Rewards, CriticalAlerts, Sharing, Settings
├── alerts_screen.dart           # Filterable AlertsScreen (All / Critical / Reminders)
├── my_patients_screen.dart      # Searchable MyPatientsScreen for clinicians
└── role_screens.dart            # Caregiver & Doctor profiles, dashboards, and AlertThreshold
test/
└── widget_test.dart             # Widget tests for Splash, AlertsScreen, and MyPatientsScreen
```

---

## Design System

Defined in [`lib/theme.dart`](lib/theme.dart):
- **Design Language**: Material 3 (`useMaterial3: true`, `Roboto` font family)
- **Color Palette**:
  - Primary Teal: `#2F6B63` (`AppColors.primary`)
  - Deep Teal: `#173F3A` (`AppColors.dark`)
  - Mint Surface: `#EAF4F1` (`AppColors.mint`)
  - Pale Background: `#F7FAF9` (`AppColors.pale`)
  - Accent Amber / Alert Red: `#E6A44B` (`AppColors.orange`) / `#C76A62` (`AppColors.red`)

---

## Tech Stack

- **Framework**: Flutter (Material 3)
- **Language**: Dart (`sdk: ^3.13.5`)
- **Packages**: `cupertino_icons` (`^1.0.8`), `flutter_lints` (`^6.0.0`)
- **Supported Targets**: Android, iOS, Web

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) compatible with Dart `^3.13.5`
- Android Studio / Xcode / Chrome (depending on target platform)

### Installation & Run

```bash
# 1. Clone the repository
git clone https://github.com/Kero-tg/FIshetek-Mobile-App-.git
cd FIshetek-Mobile-App-

# 2. Install dependencies
flutter pub get

# 3. Run the application
flutter run
```

---

## Running Tests & Static Analysis

```bash
# Run widget tests
flutter test

# Run Dart / Flutter analyzer
flutter analyze
```

Current widget tests in [`test/widget_test.dart`](test/widget_test.dart) cover:
- Splash-to-onboarding transition on app launch
- `AlertsScreen` alert rendering and category tab filtering (`All`, `Critical`, `Reminders`)
- `MyPatientsScreen` patient list rendering, status badges, and live search filtering

---

## Current Scope

- Application state is currently stored in memory via `AppState` (`lib/app_state.dart`) with sample patient, alert, and permission data to support end-to-end UI navigation and prototyping.
- Backend API integration, persistent local storage, and live Bluetooth/AI services are planned for future milestones.
