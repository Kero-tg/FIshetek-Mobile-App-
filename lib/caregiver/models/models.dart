enum PatientStatus { stable, needsAttention }

class Patient {
  final String id;
  final String name;
  final int age;
  final List<String> conditions;
  final PatientStatus status;

  const Patient({
    required this.id,
    required this.name,
    required this.age,
    required this.conditions,
    required this.status,
  });

  /// Short condition shown in the patient list (e.g. "Diabetes T2").
  String get primaryCondition => conditions.first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.map((p) => p.isEmpty ? '' : p[0]).take(2).join().toUpperCase();
  }
}

enum AlertType { critical, medication, reading }

class AlertItem {
  final String id;
  final AlertType type;
  final String title;
  final String subtitle;
  final String detail;
  final String time;

  const AlertItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.time,
  });
}

/// Editable follow-up plan thresholds.
class PlanThresholds {
  final double high;
  final double low;
  final bool checkIn;
  final bool notifyCaregiver;

  const PlanThresholds({
    this.high = 250,
    this.low = 70,
    this.checkIn = true,
    this.notifyCaregiver = true,
  });

  PlanThresholds copyWith(
          {double? high, double? low, bool? checkIn, bool? notifyCaregiver}) =>
      PlanThresholds(
        high: high ?? this.high,
        low: low ?? this.low,
        checkIn: checkIn ?? this.checkIn,
        notifyCaregiver: notifyCaregiver ?? this.notifyCaregiver,
      );
}
