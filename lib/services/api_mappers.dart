/// Bidirectional adapters between FiS7etk Flutter UI labels and backend REST enums/keys.
class ApiMappers {
  ApiMappers._();

  static const Map<String, String> _uiToApiGender = {
    'Male': 'Male',
    'Female': 'Female',
    'Prefer not to say': 'Unspecified',
    'Unspecified': 'Unspecified',
  };

  static const Map<String, String> _apiToUiGender = {
    'Male': 'Male',
    'Female': 'Female',
    'Unspecified': 'Prefer not to say',
  };

  static String? genderToApi(String? uiGender) =>
      uiGender == null ? null : (_uiToApiGender[uiGender] ?? 'Unspecified');

  static String genderToUi(String? apiGender) =>
      _apiToUiGender[apiGender] ?? 'Prefer not to say';

  static const Map<String, String> _uiToApiCondition = {
    'Diabetes': 'Diabetes',
    'Hypertension': 'Hypertension',
    'Asthma': 'Asthma',
    'Heart failure': 'HeartFailure',
    'HeartFailure': 'HeartFailure',
    'COPD': 'COPD',
  };

  static const Map<String, String> _apiToUiCondition = {
    'Diabetes': 'Diabetes',
    'Hypertension': 'Hypertension',
    'Asthma': 'Asthma',
    'HeartFailure': 'Heart failure',
    'COPD': 'COPD',
  };

  static String conditionToApi(String uiCondition) =>
      _uiToApiCondition[uiCondition] ?? uiCondition;

  static String conditionToUi(String apiCondition) =>
      _apiToUiCondition[apiCondition] ?? apiCondition;

  static String? diabetesTypeToApi(String? uiType) {
    if (uiType == null || uiType.isEmpty) return null;
    if (uiType.contains('1')) return 'Type 1';
    if (uiType.contains('2')) return 'Type 2';
    return null;
  }

  static String diabetesTypeToUi(String? apiType) {
    if (apiType == null || apiType.isEmpty) return 'Type 2 Diabetes';
    if (apiType.contains('1')) return 'Type 1 Diabetes';
    if (apiType.contains('2')) return 'Type 2 Diabetes';
    return apiType;
  }

  static const Map<String, String> uiToApiPermissionKey = {
    'Glucose readings': 'glucose_readings',
    'Blood pressure & weight': 'bp_and_weight',
    'Medication data': 'medication_data',
    'Symptoms & meals': 'symptoms_and_meals',
    'Reports & AI insights': 'reports_and_ai',
  };

  static const Map<String, String> apiToUiPermissionKey = {
    'glucose_readings': 'Glucose readings',
    'bp_and_weight': 'Blood pressure & weight',
    'medication_data': 'Medication data',
    'symptoms_and_meals': 'Symptoms & meals',
    'reports_and_ai': 'Reports & AI insights',
  };

  static Map<String, String> permissionsToUi(Map<String, dynamic>? apiPerms) {
    final result = <String, String>{};
    for (final entry in apiToUiPermissionKey.entries) {
      result[entry.value] = apiPerms?[entry.key]?.toString() ?? 'Allowed';
    }
    return result;
  }

  static Map<String, String> permissionsToApi(Map<String, String> uiPerms) {
    final result = <String, String>{};
    for (final entry in uiPerms.entries) {
      final apiKey = uiToApiPermissionKey[entry.key] ?? entry.key;
      result[apiKey] = entry.value;
    }
    return result;
  }

  static String activityIntensityToApi(String uiIntensity) {
    switch (uiIntensity.toLowerCase()) {
      case 'light':
      case 'low':
        return 'Low';
      case 'intense':
      case 'high':
        return 'High';
      default:
        return 'Moderate';
    }
  }

  static String activityIntensityToUi(String? apiIntensity) {
    switch ((apiIntensity ?? '').toLowerCase()) {
      case 'low':
        return 'Light';
      case 'high':
        return 'Intense';
      default:
        return 'Moderate';
    }
  }

  static String reportRangeToApi(String uiRange) {
    switch (uiRange) {
      case 'Today':
      case 'daily':
        return 'daily';
      case '30 days':
      case 'monthly':
        return 'monthly';
      case '3 months':
      case 'quarterly':
        return 'quarterly';
      case '7 days':
      case 'weekly':
      default:
        return 'weekly';
    }
  }

  static String medicationFormToApi(String uiForm) {
    switch (uiForm.toLowerCase()) {
      case 'inhaler':
        return 'inhaler';
      case 'injection':
      case 'insulin':
        return 'injection';
      case 'liquid':
        return 'liquid';
      case 'other':
        return 'other';
      default:
        return 'pill';
    }
  }

  static String repeatRuleToApi(String uiRepeat) {
    switch (uiRepeat.toLowerCase()) {
      case 'twice daily':
      case 'twice_daily':
        return 'twice_daily';
      case 'weekly':
        return 'weekly';
      case 'as needed':
      case 'as_needed':
        return 'as_needed';
      default:
        return 'daily';
    }
  }

  static String repeatRuleToUi(String? apiRepeat) {
    switch (apiRepeat) {
      case 'twice_daily':
        return 'Twice daily';
      case 'weekly':
        return 'Weekly';
      case 'as_needed':
        return 'As needed';
      default:
        return 'Daily';
    }
  }

  /// Formats `HH:mm AM/PM` or free-text time to 24h `HH:mm` required by backend regex `^([01]\d|2[0-3]):[0-5]\d$`.
  static String timeTo24Hour(String raw) {
    final trimmed = raw.trim();
    final hhmm24 = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').firstMatch(trimmed);
    if (hhmm24 != null) {
      final h = hhmm24.group(1)!.padLeft(2, '0');
      final m = hhmm24.group(2)!;
      return '$h:$m';
    }
    final amPm = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (amPm != null) {
      var h = int.parse(amPm.group(1)!);
      final m = amPm.group(2)!;
      final period = amPm.group(3)!.toUpperCase();
      if (period == 'PM' && h < 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      return '${h.toString().padLeft(2, '0')}:$m';
    }
    return '08:00';
  }

  /// Formats a `HH:mm` 24h string for clean display (e.g. `8:00 AM`).
  static String format24HourForDisplay(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$displayH:${m.toString().padLeft(2, '0')} $period';
  }

  static String formatTimestamp(String? iso) {
    if (iso == null || iso.isEmpty) return 'Just now';
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return iso;
    final now = DateTime.now();
    final diff = now.difference(parsed);
    if (diff.inMinutes.abs() < 1) return 'Just now';
    if (diff.inMinutes > 0 && diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours > 0 && diff.inHours < 24 && parsed.day == now.day) {
      return '${diff.inHours}h ago';
    }
    final h = parsed.hour == 0 ? 12 : (parsed.hour > 12 ? parsed.hour - 12 : parsed.hour);
    final period = parsed.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$h:${parsed.minute.toString().padLeft(2, '0')} $period';
    if (parsed.year == now.year && parsed.month == now.month && parsed.day == now.day) {
      return 'Today, $timeStr';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (parsed.year == yesterday.year &&
        parsed.month == yesterday.month &&
        parsed.day == yesterday.day) {
      return 'Yesterday, $timeStr';
    }
    return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')} $timeStr';
  }

  static int computeAgeFromDob(String? dob) {
    if (dob == null || dob.isEmpty) return 45;
    final dt = DateTime.tryParse(dob);
    if (dt == null) return 45;
    final now = DateTime.now();
    var age = now.year - dt.year;
    if (now.month < dt.month || (now.month == dt.month && now.day < dt.day)) {
      age -= 1;
    }
    return age < 0 ? 0 : age;
  }

  static double? toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static int? toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value.toString());
  }
}
