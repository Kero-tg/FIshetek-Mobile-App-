class AppState {
  AppState._();
  static final AppState instance = AppState._();

  String role = 'Patient';
  String name = '';
  String age = '';
  String weight = '';
  String height = '';
  final Set<String> conditions = {};
  String diabetesType = '';
  final List<Map<String, String>> medications = [];
  final List<Map<String, dynamic>> glucoseReadings = [];
  final Set<String> symptoms = {};
  String lifestyleActivity = '';
  String lifestyleSleep = '';
  String lifestyleMeals = '';
  bool isLoggedIn = false;
  bool profileSetupComplete = false;
  final List<String> linkedPatients = ['Sarah Ahmed', 'Omar Hassan'];
  String selectedPatient = 'Sarah Ahmed';
  final List<String> accessRequests = [];
  final List<Map<String, String>> alerts = [
    {
      'title': 'High glucose reading',
      'detail': 'Sarah recorded 286 mg/dL',
      'time': '10 min ago',
    },
    {
      'title': 'Medication missed',
      'detail': 'Omar missed Metformin',
      'time': '1 hour ago',
    },
  ];
  final Map<String, String> patientPermissions = {
    'Glucose readings': 'Allowed',
    'Medication data': 'Allowed',
    'Reports': 'Allowed',
    'AI insights': 'Ask first',
  };
  final List<String> followUps = ['Review glucose log', 'Medication check-in'];
  int glucoseAlertThreshold = 250;
}
