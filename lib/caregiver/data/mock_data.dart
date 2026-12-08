import 'dart:math' as math;
import '../models/models.dart';

/// UI-prototype mock data. NOT real medical data.
/// Replace with repository/API calls later.
class MockData {
  static const michaelChen = Patient(
    id: 'p0',
    name: 'Michael Chen',
    age: 58,
    conditions: ['Type 2 Diabetes', 'Chronic Kidney Disease'],
    status: PatientStatus.stable,
  );

  static const patients = <Patient>[
    Patient(id: 'p1', name: 'John Smith', age: 62, conditions: ['Diabetes T2'], status: PatientStatus.stable),
    Patient(id: 'p2', name: 'María Lopez', age: 54, conditions: ['Hypertension'], status: PatientStatus.needsAttention),
    Patient(id: 'p3', name: 'Robert Wilson', age: 47, conditions: ['Asthma'], status: PatientStatus.stable),
    Patient(id: 'p4', name: 'Emily Patel', age: 39, conditions: ['Diabetes T2'], status: PatientStatus.stable),
  ];

  static const alerts = <AlertItem>[
    AlertItem(
      id: 'a1',
      type: AlertType.critical,
      title: 'Critical: High reading',
      subtitle: '320 mg/dL at 2:30 PM',
      detail: 'Your reading is very high.\nConsider seeking medical advice.',
      time: '2:30 PM',
    ),
    AlertItem(
      id: 'a2',
      type: AlertType.medication,
      title: 'Missed medication',
      subtitle: 'Metformin 8:00 AM',
      detail: 'You missed your scheduled\ndose today.',
      time: '8:00 AM',
    ),
    AlertItem(
      id: 'a3',
      type: AlertType.reading,
      title: 'Reading logged',
      subtitle: 'Glucose 110 mg/dL at 9:00 AM',
      detail: 'Your reading has been recorded.',
      time: '9:00 AM',
    ),
  ];

  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static final _end = DateTime(2026, 4, 16);

  static String _label(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  /// Glucose series for the 7D / 30D / 90D filters (deterministic).
  static List<double> glucoseValues(int days) {
    if (days == 7) return [108, 88, 104, 84, 87, 92, 110];
    return List.generate(days, (i) {
      final v = 105 + 22 * math.sin(i * 0.9) + 8 * math.cos(i * 0.37);
      return (v + (i == days - 12 ? 70 : 0)).roundToDouble();
    });
  }

  static List<String> glucoseLabels(int days) => List.generate(
      days, (i) => _label(_end.subtract(Duration(days: days - 1 - i))));

  static const history = <({String date, String value, String note})>[
    (date: 'Apr 16, 8:10 AM', value: '112 mg/dL', note: 'Fasting'),
    (date: 'Apr 15, 9:05 PM', value: '92 mg/dL', note: 'After dinner'),
    (date: 'Apr 14, 8:00 AM', value: '87 mg/dL', note: 'Fasting'),
    (date: 'Apr 13, 8:20 AM', value: '84 mg/dL', note: 'Fasting'),
    (date: 'Apr 12, 1:30 PM', value: '104 mg/dL', note: 'Before lunch'),
    (date: 'Apr 11, 8:15 AM', value: '88 mg/dL', note: 'Fasting'),
  ];

  static const medications = <({String name, String dose, String time})>[
    (name: 'Metformin', dose: '500 mg', time: '8:00 AM'),
    (name: 'Lisinopril', dose: '10 mg', time: '9:00 PM'),
  ];
}
