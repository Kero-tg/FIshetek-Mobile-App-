import 'package:flutter/material.dart';

import '../caregiver/screens/alerts_screen.dart' as caregiver_alerts;
import '../caregiver/screens/caregiver_shells.dart';
import '../caregiver/screens/link_patient_screen.dart';
import '../caregiver/screens/patient_details_screen.dart';
import '../caregiver/screens/request_declined_screen.dart';
import '../screens/auth/screens.dart';
import '../screens/doctor/my_patients_screen.dart';
import '../screens/doctor/role_screens.dart' hide RequestDeclinedScreen;
import '../screens/patient/alerts_screen.dart' as patient_alerts;
import '../screens/patient/feature_screens.dart';
import '../screens/patient/health_screens.dart';
import '../screens/patient/patient_extra_screens.dart';
import '../screens/patient/tracking_screens.dart';

/// Centralized route map for all Patient, Caregiver, and Doctor flows.
Map<String, WidgetBuilder> buildAppRoutes() => {
      '/': (_) => const SplashScreen(),
      '/onboarding': (_) => const OnboardingScreen(),
      '/login': (_) => const LoginScreen(),
      '/register': (_) => const RegisterScreen(),
      '/role': (_) => const RoleSelectionScreen(),
      '/profile': (_) => const PatientProfileScreen(),
      '/conditions': (_) => const ConditionSelectionScreen(),
      '/diabetes': (_) => const DiabetesTypeScreen(),
      '/home': (_) => const PatientHomeScreen(),
      '/glucose': (_) => const BloodGlucoseScreen(),
      '/checkin': (_) => const DailyCheckInScreen(),
      '/devices': (_) => const ConnectedDevicesScreen(),
      '/medications': (_) => const MedicationManagementScreen(),
      '/add-medication': (_) => const AddMedicationScreen(),
      '/symptoms': (_) => const SymptomTrackingScreen(),
      '/lifestyle': (_) => const LifestyleTrackingScreen(),
      '/reports': (_) => const ReportsScreen(),
      '/ai': (_) => const AiAssistantScreen(),
      '/rewards': (_) => const RewardsScreen(),
      '/alerts': (_) => const patient_alerts.AlertsScreen(),
      '/critical-alerts': (_) => const patient_alerts.AlertsScreen(),
      '/sharing': (_) => const SharingPermissionsScreen(),
      '/settings': (_) => const ProfileSettingsScreen(),
      '/caregiver-profile': (_) => const CaregiverProfileScreen(),
      '/caregiver-link': (_) =>
          const LinkPatientScreen(onLinkedRoute: '/caregiver-home'),
      '/caregiver-home': (_) => const CaregiverHomeShell(),
      '/caregiver-patients': (_) => const PatientsShell(),
      '/caregiver-patient': (_) => const PatientDetailsScreen(),
      '/caregiver-alerts': (_) => const caregiver_alerts.AlertsScreen(),
      '/request-declined': (_) => const RequestDeclinedScreen(),
      '/doctor-profile': (_) => const DoctorProfileScreen(),
      '/doctor-request': (_) => const DoctorRequestScreen(),
      '/my-patients': (_) => const MyPatientsScreen(),
      '/doctor-home': (_) => const MyPatientsScreen(),
      '/doctor-patient': (_) => const DoctorPatientScreen(),
      '/threshold': (_) => const AlertThresholdScreen(),
      '/doctor-alerts': (_) => const DoctorAlertsScreen(),
      '/doctor-profile-settings': (_) => const DoctorProfileSettingsScreen(),
    };
