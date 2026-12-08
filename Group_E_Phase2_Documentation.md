# FiS7etk — Chronic Disease Monitoring & Management App
## Phase 2 Documentation (Group E)

- **Course:** Professional Training in Mobile Apps
- **Submission:** Phase 2 — Flutter UI Implementation & Updated Documentation
- **Group No.:** Group E
- **Project Folder:** `Enhanced 2/`
- **GitHub Repository:** `[Insert public GitHub repository link here]`

| Team Member | ID |
|---|---|
| Kerolous Emad Atef Azmy | 241008584 |
| Kirollos George Ayad Rashed | 241008905 |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 |
| Sara Emad Farid Tadros | 241008802 |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 |
| Marina Medhat Fathy Malaty | 242008536 |
| Omnia Safwat Mohamed Sherif | 242008502 |

---

## 1.1 Phase 1 Updates

### App Summary (from Phase 1)
**FiS7etk** is a chronic disease monitoring and self-management mobile application supporting **Diabetes (Type 1 & Type 2)**, **Hypertension**, **Asthma**, **Heart Failure**, and **COPD**. Using a **Dynamic Disease Profiling** approach, the app adapts its tracking fields, symptoms, and reminders to each patient's selected conditions while connecting **Patients**, **Caregivers**, and **Doctors** in a single consent-based loop.

### Changelog (Phase 1 → Phase 2)
1. **Screens & Navigation Expansion (30 Wireframes → 38 Named Routes / 36 Unique Screens):**
   - All 30 screens from the Phase 1 user flow were implemented in Flutter.
   - **Role-specific separation for shared concepts:** While Phase 1 represented shared screens (e.g., *Profile Setup* #23, *Alerts* #27, *Profile & Settings* #22) as single boxes, Phase 2 separates Caregiver and Doctor flows into dedicated routes (`/caregiver-profile`, `/doctor-profile`, `/caregiver-alerts`, `/doctor-alerts`, `/doctor-profile-settings`) and dedicated bottom-navigation shells (`CaregiverHomeShell`, `PatientsShell`) so each role has tailored fields and navigation chrome.
   - **Additional alias & sub-flow routes:** `/critical-alerts` (patient alert/SOS view), `/caregiver-patients` & `/caregiver-patient` (dedicated caregiver patient list and detail view), and `/doctor-home` (alias for `/my-patients`) were added for smooth multi-role navigation.
2. **Design System Unification ("Vital Sanctuary"):**
   - All screens were unified under the **Vital Sanctuary** palette (`#2E8B75` Primary Calm Forest, `#1F6B58` Dark Green, `#3D9E87` Secondary Green, `#E8F5EF` Light Mint, `#F4FAF6` Calm Tint Background, `#FFFFFF` Surface, `#24332E` Primary Text, `#DC2626` Critical/SOS) and typography scale in `lib/theme/app_theme.dart`.
   - `lib/caregiver/theme/caregiver_theme.dart` maps caregiver tokens directly to `AppColors` and `appTheme()` so there are no mismatched colors or fonts.
3. **Architecture & Clean Code Refactor (`Enhanced 2`):**
   - Reorganized flat files into a modular structure (`routes/`, `theme/`, `data/`, `screens/auth/`, `screens/patient/`, `screens/doctor/`, `caregiver/`) with centralized named routing in `buildAppRoutes()`.
4. **Phase 2 Scope Compliance (Mock Data Only):**
   - All data is served from in-memory Dart mock data (`lib/data/app_state.dart` and `lib/caregiver/data/mock_data.dart`) with interactive UI state (`setState`), form validation, and visual feedback (`SnackBar` / dialogs) — no REST APIs, Firebase, or external databases.

---

## 1.2 Project Structure

```text
Enhanced 2/lib/
├── main.dart                           # App entry point; initializes MaterialApp with appTheme() and buildAppRoutes()
├── routes/
│   └── app_routes.dart                 # Centralized named route map (38 routes covering Patient, Caregiver & Doctor flows)
├── theme/
│   └── app_theme.dart                  # Unified Vital Sanctuary ColorScheme, AppColors tokens, TextTheme & ThemeData
├── data/
│   └── app_state.dart                  # In-memory mock state & dummy data for Patient and Doctor flows
├── screens/
│   ├── auth/
│   │   └── screens.dart                # Splash, Onboarding, Login, Register, Role Selection (screens 01–05)
│   ├── patient/
│   │   ├── feature_screens.dart        # Patient profile setup, condition selection, diabetes type (screens 06–08)
│   │   ├── health_screens.dart         # Patient home, blood glucose/vitals logging, daily check-in (screens 09–11)
│   │   ├── tracking_screens.dart       # Connected devices, medications, add medicine, symptoms, lifestyle (screens 12–16)
│   │   ├── patient_extra_screens.dart  # Reports, AI assistant, rewards, critical alerts, sharing, settings (screens 17–22)
│   │   └── alerts_screen.dart          # Patient critical alert & SOS action screen
│   └── doctor/
│       ├── my_patients_screen.dart     # Doctor authorized patient list with search & attention flags (screen 28)
│       └── role_screens.dart           # Doctor profile, access request, patient details, thresholds, alerts, settings (screens 23–25, 27, 29–30)
└── caregiver/
    ├── data/
    │   └── mock_data.dart              # Caregiver mock patient profiles, readings & alert lists
    ├── models/
    │   └── models.dart                 # Strongly typed Dart models (PatientProfile, AlertItem, etc.)
    ├── screens/
    │   ├── caregiver_shells.dart       # Bottom-navigation shells (CaregiverHomeShell, PatientsShell)
    │   ├── caregiver_home_screen.dart  # Caregiver home dashboard (screen 26)
    │   ├── patients_screen.dart        # Caregiver linked patients list
    │   ├── patient_details_screen.dart # Caregiver read-only patient details & glucose chart
    │   ├── link_patient_screen.dart    # Link to patient via code/invite link (screen 24)
    │   ├── request_declined_screen.dart# Request declined state with retry (screen 25)
    │   └── alerts_screen.dart          # Caregiver alerts feed with filter tabs & quick call (screen 27)
    ├── theme/
    │   └── caregiver_theme.dart        # Caregiver theme tokens mapped to unified AppColors
    └── widgets/
        ├── cards.dart                  # Reusable patient, metric & alert cards
        ├── common.dart                 # Shared buttons, badges, headers & layout helpers
        └── glucose_chart.dart          # Custom glucose trend chart widget
```

---

## 1.3 Screens Mapping

> **Note:** Replace `[Add Design Screenshot]` and `[Add App Screenshot]` with side-by-side images before exporting `Group_E_Phase2.pdf`.

### A. Shared Auth & Onboarding (Phase 1 Screens 01–05)
| Phase 1 # | Design Screen Name | Flutter File & Widget Class | Route Name | Design vs. Running App |
|---|---|---|---|---|
| 01 | Splash | `screens/auth/screens.dart` → `SplashScreen` | `/` | `[Design]` / `[App]` |
| 02 | Onboarding | `screens/auth/screens.dart` → `OnboardingScreen` | `/onboarding` | `[Design]` / `[App]` |
| 03 | Login | `screens/auth/screens.dart` → `LoginScreen` | `/login` | `[Design]` / `[App]` |
| 04 | Register | `screens/auth/screens.dart` → `RegisterScreen` | `/register` | `[Design]` / `[App]` |
| 05 | Who are you? (Role) | `screens/auth/screens.dart` → `RoleSelectionScreen` | `/role` | `[Design]` / `[App]` |

### B. Patient Flow (Phase 1 Screens 06–22)
| Phase 1 # | Design Screen Name | Flutter File & Widget Class | Route Name | Design vs. Running App |
|---|---|---|---|---|
| 06 | Patient: Profile Setup | `screens/patient/feature_screens.dart` → `PatientProfileScreen` | `/profile` | `[Design]` / `[App]` |
| 07 | Patient: Select Conditions | `screens/patient/feature_screens.dart` → `ConditionSelectionScreen` | `/conditions` | `[Design]` / `[App]` |
| 08 | Patient: Diabetes Type | `screens/patient/feature_screens.dart` → `DiabetesTypeScreen` | `/diabetes` | `[Design]` / `[App]` |
| 09 | Patient Home | `screens/patient/health_screens.dart` → `PatientHomeScreen` | `/home` | `[Design]` / `[App]` |
| 10 | Log Reading | `screens/patient/health_screens.dart` → `BloodGlucoseScreen` | `/glucose` | `[Design]` / `[App]` |
| 11 | Daily Check-in | `screens/patient/health_screens.dart` → `DailyCheckInScreen` | `/checkin` | `[Design]` / `[App]` |
| 12 | Device Sync | `screens/patient/tracking_screens.dart` → `ConnectedDevicesScreen` | `/devices` | `[Design]` / `[App]` |
| 13 | Medications | `screens/patient/tracking_screens.dart` → `MedicationManagementScreen` | `/medications` | `[Design]` / `[App]` |
| 14 | Add Medicine | `screens/patient/tracking_screens.dart` → `AddMedicationScreen` | `/add-medication` | `[Design]` / `[App]` |
| 15 | Symptoms | `screens/patient/tracking_screens.dart` → `SymptomTrackingScreen` | `/symptoms` | `[Design]` / `[App]` |
| 16 | Meals & Activity | `screens/patient/tracking_screens.dart` → `LifestyleTrackingScreen` | `/lifestyle` | `[Design]` / `[App]` |
| 17 | Reports | `screens/patient/patient_extra_screens.dart` → `ReportsScreen` | `/reports` | `[Design]` / `[App]` |
| 18 | AI Assistant | `screens/patient/patient_extra_screens.dart` → `AiAssistantScreen` | `/ai` | `[Design]` / `[App]` |
| 19 | Rewards | `screens/patient/patient_extra_screens.dart` → `RewardsScreen` | `/rewards` | `[Design]` / `[App]` |
| 20 | Critical Alert (Patient) | `screens/patient/alerts_screen.dart` → `AlertsScreen` | `/alerts`, `/critical-alerts` | `[Design]` / `[App]` |
| 21 | Sharing & Permissions | `screens/patient/patient_extra_screens.dart` → `SharingPermissionsScreen` | `/sharing` | `[Design]` / `[App]` |
| 22 | Profile & Settings | `screens/patient/patient_extra_screens.dart` → `ProfileSettingsScreen` | `/settings` | `[Design]` / `[App]` |

### C. Caregiver Flow (Phase 1 Screens 23–27 + Phase 2 Extensions)
| Phase 1 # | Design Screen Name | Flutter File & Widget Class | Route Name | Design vs. Running App |
|---|---|---|---|---|
| 23 | Caregiver: Profile Setup | `screens/doctor/role_screens.dart` → `CaregiverProfileScreen` | `/caregiver-profile` | `[Design]` / `[App]` |
| 24 | Caregiver: Link to Patient | `caregiver/screens/link_patient_screen.dart` → `LinkPatientScreen` | `/caregiver-link` | `[Design]` / `[App]` |
| 25 | Caregiver: Request Declined | `caregiver/screens/request_declined_screen.dart` → `RequestDeclinedScreen` | `/request-declined` | `[Design]` / `[App]` |
| 26 | Caregiver Home | `caregiver/screens/caregiver_shells.dart` → `CaregiverHomeShell` (`CaregiverHomeScreen`) | `/caregiver-home` | `[Design]` / `[App]` |
| 27 | Caregiver Alerts | `caregiver/screens/alerts_screen.dart` → `AlertsScreen` | `/caregiver-alerts` | `[Design]` / `[App]` |
| Ext | Caregiver Patients List | `caregiver/screens/caregiver_shells.dart` → `PatientsShell` (`PatientsScreen`) | `/caregiver-patients` | `[N/A]` / `[App]` |
| Ext | Caregiver Patient Details | `caregiver/screens/patient_details_screen.dart` → `PatientDetailsScreen` | `/caregiver-patient` | `[N/A]` / `[App]` |

### D. Doctor Flow (Phase 1 Screens 23–24, 27–30 + Phase 2 Extensions)
| Phase 1 # | Design Screen Name | Flutter File & Widget Class | Route Name | Design vs. Running App |
|---|---|---|---|---|
| 23 | Doctor: Profile Setup | `screens/doctor/role_screens.dart` → `DoctorProfileScreen` | `/doctor-profile` | `[Design]` / `[App]` |
| 24 | Doctor: Request Access | `screens/doctor/role_screens.dart` → `DoctorRequestScreen` | `/doctor-request` | `[Design]` / `[App]` |
| 28 | Doctor: My Patients | `screens/doctor/my_patients_screen.dart` → `MyPatientsScreen` | `/my-patients`, `/doctor-home` | `[Design]` / `[App]` |
| 29 | Doctor: Patient Details | `screens/doctor/role_screens.dart` → `DoctorPatientScreen` | `/doctor-patient` | `[Design]` / `[App]` |
| 30 | Doctor: Follow-up Plan & Thresholds | `screens/doctor/role_screens.dart` → `AlertThresholdScreen` | `/threshold` | `[Design]` / `[App]` |
| 27 | Doctor: Alerts | `screens/doctor/role_screens.dart` → `DoctorAlertsScreen` | `/doctor-alerts` | `[Design]` / `[App]` |
| 22 | Doctor: Profile & Settings | `screens/doctor/role_screens.dart` → `DoctorProfileSettingsScreen` | `/doctor-profile-settings` | `[Design]` / `[App]` |

---

## 1.4 Team Task Distribution

> **Note:** Verify and adjust assignments below to match each member's individual discussion preparation.

| Team Member | ID | Assigned Screens, Widgets & Features |
|---|---|---|
| Kerolous Emad Atef Azmy | 241008584 | Project Architecture (`main.dart`, `app_routes.dart`), Unified Theme (`app_theme.dart`), Auth & Onboarding (`SplashScreen`, `OnboardingScreen`, `LoginScreen`, `RegisterScreen`, `RoleSelectionScreen`) |
| Kirollos George Ayad Rashed | 241008905 | Patient Onboarding & Profile (`PatientProfileScreen`, `ConditionSelectionScreen`, `DiabetesTypeScreen`), In-Memory State (`app_state.dart`) |
| Mohamed Soliman Mohamed Soliman Ali | 241009247 | Patient Core Vitals (`PatientHomeScreen`, `BloodGlucoseScreen`, `DailyCheckInScreen`) |
| Khaled Ahmed Abdelzaher Abdallah | 241008653 | Patient Tracking & Medications (`ConnectedDevicesScreen`, `MedicationManagementScreen`, `AddMedicationScreen`, `SymptomTrackingScreen`, `LifestyleTrackingScreen`) |
| Sara Emad Farid Tadros | 241008802 | Patient Analytics & AI (`ReportsScreen`, `AiAssistantScreen`, `RewardsScreen`) |
| Basmala Mohamed Hussein Mohamed Ali | 241008526 | Patient Safety & Consent (`AlertsScreen` / Critical Alert SOS, `SharingPermissionsScreen`, `ProfileSettingsScreen`) |
| Marina Medhat Fathy Malaty | 242008536 | Caregiver Flow & Widgets (`CaregiverHomeShell`, `CaregiverHomeScreen`, `PatientsShell`, `PatientsScreen`, `PatientDetailsScreen`, `LinkPatientScreen`, `RequestDeclinedScreen`, `caregiver/widgets/*`) |
| Omnia Safwat Mohamed Sherif | 242008502 | Doctor Flow & Caregiver Alerts (`DoctorProfileScreen`, `DoctorRequestScreen`, `MyPatientsScreen`, `DoctorPatientScreen`, `AlertThresholdScreen`, `DoctorAlertsScreen`, `DoctorProfileSettingsScreen`, `caregiver/screens/alerts_screen.dart`) |
