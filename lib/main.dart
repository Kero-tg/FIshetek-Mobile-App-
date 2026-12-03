import 'package:flutter/material.dart';

import 'alerts_screen.dart';
import 'my_patients_screen.dart';
import 'screens.dart';
import 'feature_screens.dart';
import 'health_screens.dart';
import 'tracking_screens.dart';
import 'patient_extra_screens.dart';
import 'role_screens.dart';
import 'theme.dart';

void main() {
  runApp(const FiS7etkApp());
}

class FiS7etkApp extends StatelessWidget {
  const FiS7etkApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FiS7etk',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      initialRoute: '/',
      routes: {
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
        '/alerts': (_) => const AlertsScreen(),
        '/critical-alerts': (_) => const AlertsScreen(),
        '/sharing': (_) => const SharingPermissionsScreen(),
        '/settings': (_) => const ProfileSettingsScreen(),
        '/caregiver-profile': (_) => const CaregiverProfileScreen(),
        '/caregiver-link': (_) => const CaregiverLinkScreen(),
        '/caregiver-home': (_) => const CaregiverDashboardScreen(),
        '/caregiver-patient': (_) => const CaregiverPatientScreen(),
        '/caregiver-alerts': (_) => const CaregiverAlertsScreen(),
        '/request-declined': (_) => const RequestDeclinedScreen(),
        '/doctor-profile': (_) => const DoctorProfileScreen(),
        '/doctor-request': (_) => const DoctorRequestScreen(),
        '/my-patients': (_) => const MyPatientsScreen(),
        '/doctor-home': (_) => const MyPatientsScreen(),
        '/doctor-patient': (_) => const DoctorPatientScreen(),
        '/threshold': (_) => const AlertThresholdScreen(),
        '/doctor-alerts': (_) => const DoctorAlertsScreen(),
        '/doctor-profile-settings': (_) => const DoctorProfileSettingsScreen(),
      },
    );
  }
}
