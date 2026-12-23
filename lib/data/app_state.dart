import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/api_mappers.dart';
import '../services/auth_api.dart';
import '../services/doctor_api.dart';
import '../services/google_auth_service.dart';
import '../services/links_api.dart';
import '../services/patient_api.dart';

part 'app_state_api.dart';

enum LinkRequestStatus { pending, approved, declined }

class LinkRequest {
  LinkRequest({
    required this.id,
    required this.requesterName,
    required this.requesterRole,
    required this.code,
    required this.time,
    this.status = LinkRequestStatus.pending,
  });

  final String id;
  final String requesterName;
  final String requesterRole; // 'Caregiver' or 'Doctor'
  final String code;
  final String time;
  LinkRequestStatus status;
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.detail,
    required this.time,
    required this.category,
    this.targetRole = 'All',
    this.isRead = false,
  });

  final String id;
  final String title;
  final String detail;
  final String time;
  final String category; // 'Critical', 'Plan', 'Request', 'Reminder'
  final String targetRole; // 'All', 'Patient', 'Caregiver', 'Doctor'
  bool isRead;
}

class AppState extends ChangeNotifier {
  AppState._() {
    configureApiClient(ApiClient(onSessionExpired: _handleSessionExpired));
  }
  static final AppState instance = AppState._();

  late ApiClient apiClient;
  late AuthApi authApi;
  late PatientApi patientApi;
  late LinksApi linksApi;
  late DoctorApi doctorApi;

  @visibleForTesting
  void configureApiClient(ApiClient client) {
    apiClient = client;
    authApi = AuthApi(client);
    patientApi = PatientApi(client);
    linksApi = LinksApi(client);
    doctorApi = DoctorApi(client);
  }

  bool isDemoMode = true;
  bool isSyncing = false;
  String? userId;
  String language = 'en';
  String timezone = 'Africa/Cairo';
  String inviteLink = '';
  bool conditionsComplete = false;
  int? pefPersonalBest;
  String caregiverPhone = '';
  String caregiverRelationship = 'Family member';
  String doctorPhone = '';
  String doctorSpecialty = '';
  String doctorLicense = '';

  // Extended clinical thresholds synced with backend follow_up_plans
  int glucoseCriticalLow = 54;
  int tirHigh = 180;
  int bpSystolicHigh = 180;
  int bpDiastolicHigh = 120;
  int bpSystolicLow = 90;
  int bpDiastolicLow = 60;
  int spo2CriticalLow = 90;
  int pefYellowPercent = 80;
  int pefRedPercent = 50;
  double hfWeightGain24hKg = 1.0;
  double hfWeightGain7dKg = 2.0;
  double? fluidLimitLiters;

  String? selectedPatientId;
  int serverAdherencePercent = 100;
  int unreadNotificationCount = 0;
  String lastSyncStatus = '';
  Map<String, dynamic>? lastAlertTriggered;

  final List<Map<String, dynamic>> medicationsDetailed = [];
  final List<Map<String, dynamic>> checkinQuestions = [];
  final List<Map<String, dynamic>> devicesDetailed = [];
  final List<Map<String, dynamic>> linkedUsers = [];
  final List<Map<String, dynamic>> rewardOffers = [];
  final List<Map<String, dynamic>> aiMessages = [];
  final List<Map<String, dynamic>> caregiverPatientsList = [];
  final List<Map<String, dynamic>> doctorPatientsList = [];
  Map<String, dynamic> selectedPatientReport = {};
  final Set<String> deniedClinicianSections = {};

  String role = 'Patient';
  ThemeMode themeMode = ThemeMode.light;

  void toggleThemeMode() {
    themeMode = themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
  String name = 'Ahmed';
  String email = 'ahmed@fis7etk.app';
  String dateOfBirth = '1990-05-14';
  String gender = 'Male';
  String age = '34';
  String weight = '76';
  String height = '175';
  String emergencyContact = '';

  final Set<String> conditions = {'Diabetes'};
  String diabetesType = 'Type 2 Diabetes';

  final List<Map<String, String>> medications = [
    {'name': 'Metformin', 'dose': '500 mg', 'time': '08:00 AM', 'taken': 'true'},
    {'name': 'Lisinopril', 'dose': '10 mg', 'time': '09:00 PM', 'taken': 'false'},
  ];

  final List<Map<String, dynamic>> glucoseReadings = [
    {
      'value': '104',
      'tag': 'Fasting',
      'time': 'Today, 08:30 AM',
      'note': 'Feeling good before breakfast',
      'status': 'Optimal',
    },
    {
      'value': '118',
      'tag': 'After meal',
      'time': 'Yesterday, 02:15 PM',
      'note': '',
      'status': 'In target',
    },
  ];

  final List<Map<String, dynamic>> bpReadings = [
    {
      'systolic': '122',
      'diastolic': '78',
      'time': 'Today, 09:00 AM',
      'note': '',
      'status': 'In target',
    },
  ];

  final List<Map<String, dynamic>> weightReadings = [
    {
      'value': '76',
      'time': 'Today, 07:45 AM',
      'note': '',
      'status': 'Stable',
    },
  ];

  final Set<String> symptoms = {};
  String symptomSeverity = 'Mild';
  String symptomNotes = '';
  final List<Map<String, String>> symptomHistory = [];

  final List<Map<String, String>> dailyCheckIns = [];

  String lifestyleActivity = '30 min walk';
  String lifestyleSleep = '7.5 hrs';
  String lifestyleMeals = 'Oatmeal & berries, Grilled chicken salad';
  final List<Map<String, String>> mealsLog = [
    {'meal': 'Breakfast', 'items': 'Oatmeal with berries', 'carbs': '35g', 'time': '08:30 AM'},
    {'meal': 'Lunch', 'items': 'Grilled chicken salad', 'carbs': '22g', 'time': '01:30 PM'},
  ];
  final List<Map<String, String>> activityLog = [
    {'activity': 'Morning Walk', 'duration': '30 min', 'intensity': 'Moderate', 'time': '07:15 AM'},
  ];

  final List<Map<String, dynamic>> connectedDevices = [
    {
      'name': 'Accu-Chek Guide',
      'type': 'Glucometer',
      'connected': true,
      'lastSync': 'Synced 2h ago',
    },
    {
      'name': 'Omron Evolv',
      'type': 'Blood Pressure Monitor',
      'connected': true,
      'lastSync': 'Synced 4h ago',
    },
    {
      'name': 'Withings Body+',
      'type': 'Smart Scale',
      'connected': false,
      'lastSync': 'Not synced yet',
    },
  ];

  int streakDays = 7;
  int streakPercent = 92;
  int points = 1240;
  final List<Map<String, dynamic>> badges = [
    {'title': '7-Day Streak', 'subtitle': 'Logged readings 7 days in a row', 'earned': true},
    {'title': 'Target Master', 'subtitle': '5 consecutive in-target readings', 'earned': true},
    {'title': 'Check-in Pro', 'subtitle': 'Completed daily check-in', 'earned': true},
    {'title': 'Activity Hero', 'subtitle': '150 min weekly exercise', 'earned': false},
  ];

  bool isLoggedIn = false;
  bool profileSetupComplete = false;

  // Linked patients & selected patient
  final List<String> linkedPatients = ['Ahmed', 'Sarah Ahmed', 'Omar Hassan'];
  String selectedPatient = 'Ahmed';
  final List<String> accessRequests = [];

  // Sharing & Permissions (Patient controls)
  final Map<String, String> patientPermissions = {
    'Glucose readings': 'Allowed',
    'Blood pressure & weight': 'Allowed',
    'Medication data': 'Allowed',
    'Symptoms & meals': 'Allowed',
    'Reports & AI insights': 'Ask first',
  };

  bool shareWithCaregiver = true;
  bool shareWithDoctor = true;
  bool emergencyAlertsAutoShare = true;
  String shareCode = '482915';

  // Doctor-managed Follow-up Plan & Thresholds (Read-only for Caregiver & Patient)
  int glucoseAlertThreshold = 250;
  int glucoseLowThreshold = 70;
  bool dailyCheckInRequired = true;
  bool notifyCaregiverOnAlert = true;
  String doctorName = 'Dr. Sara Mahmoud';
  String doctorPlanNotes =
      'Keep fasting glucose 80–130 mg/dL. Take Metformin 500 mg with breakfast and walk 30 min daily.';
  String lastPlanUpdateTime = 'Today, 09:00 AM';

  final List<String> followUps = [
    'Keep glucose within 80–130 mg/dL',
    'Log readings twice daily',
    'Take Metformin 500 mg as scheduled',
  ];

  // Live Link Requests
  final List<LinkRequest> linkRequests = [
    LinkRequest(
      id: 'req_1',
      requesterName: 'Mona Ali',
      requesterRole: 'Caregiver',
      code: '482915',
      time: 'Today, 10:15 AM',
      status: LinkRequestStatus.approved,
    ),
  ];

  // Live Notifications across Patient, Caregiver, and Doctor
  final List<AppNotification> notifications = [
    AppNotification(
      id: 'n_1',
      title: 'Critical: High reading',
      detail: 'Glucose 320 mg/dL at 2:30 PM',
      time: '2:30 PM',
      category: 'Critical',
      targetRole: 'All',
    ),
    AppNotification(
      id: 'n_2',
      title: 'Medication reminder',
      detail: 'Lisinopril 10 mg due at 09:00 PM',
      time: '8:00 AM',
      category: 'Reminder',
      targetRole: 'Patient',
    ),
    AppNotification(
      id: 'n_3',
      title: 'Follow-up plan active',
      detail: 'Dr. Sara Mahmoud set target range 70–250 mg/dL.',
      time: '9:00 AM',
      category: 'Plan',
      targetRole: 'All',
    ),
  ];

  // Legacy list kept for compatibility with existing alert cards
  final List<Map<String, String>> alerts = [
    {
      'title': 'Critical: High reading',
      'detail': 'Glucose 320 mg/dL at 2:30 PM',
      'time': '2:30 PM',
      'severity': 'Critical',
    },
    {
      'title': 'Medication missed',
      'detail': 'Metformin 8:00 AM',
      'time': '8:00 AM',
      'severity': 'Reminder',
    },
  ];

  String get latestGlucoseValue => glucoseReadings.isNotEmpty
      ? '${glucoseReadings.first['value']}'
      : (isDemoMode ? '104' : '--');

  String get latestGlucoseStatus => glucoseReadings.isNotEmpty
      ? '${glucoseReadings.first['status']}'
      : (isDemoMode ? 'Optimal' : 'No data');

  String get latestBpValue => bpReadings.isNotEmpty
      ? '${bpReadings.first['systolic']}/${bpReadings.first['diastolic']}'
      : (isDemoMode ? '122/78' : '--/--');

  String get latestWeightValue => weightReadings.isNotEmpty
      ? '${weightReadings.first['value']}'
      : (isDemoMode ? weight : (weight.isNotEmpty ? weight : '--'));

  int get medicationAdherencePercent {
    if (!isDemoMode && medicationsDetailed.isNotEmpty) {
      return serverAdherencePercent;
    }
    if (medications.isEmpty) return 100;
    final taken = medications.where((m) => m['taken'] == 'true').length;
    return ((taken / medications.length) * 100).round();
  }

  bool isDataAllowed(String permissionKey) =>
      patientPermissions[permissionKey] == 'Allowed';

  List<AppNotification> notificationsFor(String targetRole) => notifications
      .where((n) => n.targetRole == 'All' || n.targetRole == targetRole)
      .toList();

  int unreadCountFor(String targetRole) =>
      notificationsFor(targetRole).where((n) => !n.isRead).length;

  void markAllRead(String targetRole) {
    for (final n in notifications) {
      if (n.targetRole == 'All' || n.targetRole == targetRole) {
        n.isRead = true;
      }
    }
    notifyListeners();
  }

  void addNotification({
    required String title,
    required String detail,
    required String category,
    String targetRole = 'All',
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        detail: detail,
        time: 'Just now',
        category: category,
        targetRole: targetRole,
      ),
    );
    notifyListeners();
  }

  /// Sends a link request from Caregiver or Doctor using the patient's shareCode.
  /// Returns 'sent', 'declined', or 'invalid'.
  String sendLinkRequest({
    required String requesterName,
    required String requesterRole,
    required String code,
  }) {
    final clean = code.trim();
    if (clean.startsWith('0')) {
      linkRequests.insert(
        0,
        LinkRequest(
          id: 'req_${DateTime.now().microsecondsSinceEpoch}',
          requesterName: requesterName,
          requesterRole: requesterRole,
          code: clean,
          time: 'Just now',
          status: LinkRequestStatus.declined,
        ),
      );
      addNotification(
        title: 'Link request declined',
        detail: '$requesterRole ($requesterName) request with code $clean was declined.',
        category: 'Request',
        targetRole: requesterRole,
      );
      return 'declined';
    }
    if (clean != shareCode) {
      return 'invalid';
    }

    accessRequests.add(clean);
    linkRequests.insert(
      0,
      LinkRequest(
        id: 'req_${DateTime.now().microsecondsSinceEpoch}',
        requesterName: requesterName,
        requesterRole: requesterRole,
        code: clean,
        time: 'Just now',
        status: LinkRequestStatus.pending,
      ),
    );
    addNotification(
      title: 'New $requesterRole link request',
      detail: '$requesterName wants to view your health data (Code $clean).',
      category: 'Request',
      targetRole: 'Patient',
    );
    return 'sent';
  }

  void respondToLinkRequest(String id, {required bool approve}) {
    final idx = linkRequests.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final req = linkRequests[idx];
    req.status = approve ? LinkRequestStatus.approved : LinkRequestStatus.declined;

    if (approve) {
      if (req.requesterRole == 'Caregiver') {
        shareWithCaregiver = true;
      } else if (req.requesterRole == 'Doctor') {
        shareWithDoctor = true;
      }
      if (!linkedPatients.contains(name)) {
        linkedPatients.insert(0, name);
      }
      selectedPatient = name;
      addNotification(
        title: 'Link request approved',
        detail: '$name approved ${req.requesterName}\'s access request.',
        category: 'Request',
        targetRole: req.requesterRole,
      );
    } else {
      addNotification(
        title: 'Link request declined',
        detail: '$name declined ${req.requesterName}\'s access request.',
        category: 'Request',
        targetRole: req.requesterRole,
      );
    }
    notifyListeners();
  }

  /// Called ONLY by Doctor to update the patient's follow-up plan & thresholds.
  void updateDoctorPlan({
    required int highThreshold,
    required int lowThreshold,
    required bool checkInRequired,
    required bool notifyCaregiver,
    required String planNotes,
  }) {
    glucoseAlertThreshold = highThreshold;
    glucoseLowThreshold = lowThreshold;
    dailyCheckInRequired = checkInRequired;
    notifyCaregiverOnAlert = notifyCaregiver;
    doctorPlanNotes = planNotes;
    lastPlanUpdateTime = 'Just now';

    addNotification(
      title: 'Follow-up plan updated by $doctorName',
      detail:
          'Thresholds: $lowThreshold–$highThreshold mg/dL. $planNotes',
      category: 'Plan',
      targetRole: 'All',
    );
  }

  void addFollowUpTask(String task) {
    final clean = task.trim();
    if (clean.isEmpty) return;
    followUps.add(clean);
    lastPlanUpdateTime = 'Just now';
    addNotification(
      title: 'New care goal added',
      detail: '$doctorName added: "$clean"',
      category: 'Plan',
      targetRole: 'All',
    );
  }

  void removeFollowUpTask(int index) {
    if (index < 0 || index >= followUps.length) return;
    final removed = followUps.removeAt(index);
    lastPlanUpdateTime = 'Just now';
    addNotification(
      title: 'Care goal updated',
      detail: '$doctorName removed: "$removed"',
      category: 'Plan',
      targetRole: 'All',
    );
  }

  void togglePermission(String key, bool allowed) {
    patientPermissions[key] = allowed ? 'Allowed' : 'Not shared';
    addNotification(
      title: 'Sharing permission updated',
      detail: '$name set "$key" to ${patientPermissions[key]}.',
      category: 'Request',
      targetRole: 'All',
    );
  }

  void setEmergencyAlertsAutoShare(bool enabled) {
    emergencyAlertsAutoShare = enabled;
    notifyListeners();
  }

  void checkGlucoseThresholdAndNotify(int value) {
    if (value >= glucoseAlertThreshold) {
      final detail = '$name logged high glucose: $value mg/dL (Threshold: $glucoseAlertThreshold)';
      alerts.insert(0, {
        'title': 'Critical: High reading',
        'detail': detail,
        'time': 'Just now',
        'severity': 'Critical',
      });
      addNotification(
        title: 'Critical: High glucose ($value mg/dL)',
        detail: detail,
        category: 'Critical',
        targetRole: 'All',
      );
    } else if (value <= glucoseLowThreshold) {
      final detail = '$name logged low glucose: $value mg/dL (Low limit: $glucoseLowThreshold)';
      alerts.insert(0, {
        'title': 'Critical: Low reading',
        'detail': detail,
        'time': 'Just now',
        'severity': 'Critical',
      });
      addNotification(
        title: 'Critical: Low glucose ($value mg/dL)',
        detail: detail,
        category: 'Critical',
        targetRole: 'All',
      );
    } else {
      notifyListeners();
    }
  }
}
