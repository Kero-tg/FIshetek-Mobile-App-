import 'api_client.dart';

class PatientApi {
  final ApiClient _client;

  PatientApi(this._client);

  Future<Map<String, dynamic>> listVitals({
    String? patientId,
    String? type,
    int page = 1,
    int limit = 30,
  }) {
    return _client.getJson(
      '/vitals',
      query: {
        if (patientId != null) 'patient_id': patientId,
        if (type != null) 'type': type,
        'page': '$page',
        'limit': '$limit',
      },
    );
  }

  Future<Map<String, dynamic>> logVital({
    required String vitalType,
    required double valuePrimary,
    double? valueSecondary,
    String? tag,
    String? note,
    String source = 'manual',
    String? recordedAt,
  }) {
    return _client.postJson(
      '/vitals',
      body: {
        'vital_type': vitalType,
        'value_primary': valuePrimary,
        if (valueSecondary != null) 'value_secondary': valueSecondary,
        if (tag != null && tag.trim().isNotEmpty) 'tag': tag.trim(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        'source': source,
        if (recordedAt != null) 'recorded_at': recordedAt,
      },
    );
  }

  Future<Map<String, dynamic>> listDevices() => _client.getJson('/devices');

  Future<Map<String, dynamic>> registerDevice({
    required String name,
    required String deviceType,
  }) {
    return _client.postJson(
      '/devices',
      body: {'name': name.trim(), 'device_type': deviceType.trim()},
    );
  }

  Future<Map<String, dynamic>> syncDevice({
    required String deviceId,
    required List<Map<String, dynamic>> readings,
  }) {
    return _client.postJson(
      '/devices/$deviceId/sync',
      body: {'readings': readings},
    );
  }

  Future<Map<String, dynamic>> listMedications({String? patientId}) {
    return _client.getJson(
      '/medications',
      query: {
        if (patientId != null) 'patient_id': patientId,
      },
    );
  }

  Future<Map<String, dynamic>> createMedication({
    required String name,
    required String dose,
    required String form,
    required String repeatRule,
    required List<String> timesJson,
    bool reminderEnabled = true,
  }) {
    return _client.postJson(
      '/medications',
      body: {
        'name': name.trim(),
        'dose': dose.trim(),
        'form': form,
        'repeat_rule': repeatRule,
        'times_json': timesJson,
        'reminder_enabled': reminderEnabled,
      },
    );
  }

  Future<Map<String, dynamic>> logDose({
    required String medicationId,
    String? scheduledAt,
  }) {
    return _client.postJson(
      '/medications/$medicationId/log',
      body: {
        if (scheduledAt != null) 'scheduled_at': scheduledAt,
        'status': 'taken',
      },
    );
  }

  Future<Map<String, dynamic>> deleteMedication(String medicationId) =>
      _client.deleteJson('/medications/$medicationId');

  Future<Map<String, dynamic>> getCheckinQuestions() =>
      _client.getJson('/checkins/questions');

  Future<Map<String, dynamic>> listCheckins({
    String? patientId,
    int page = 1,
    int limit = 20,
  }) {
    return _client.getJson(
      '/checkins',
      query: {
        if (patientId != null) 'patient_id': patientId,
        'page': '$page',
        'limit': '$limit',
      },
    );
  }

  Future<Map<String, dynamic>> submitCheckin({
    required String feeling,
    required List<Map<String, String>> answers,
    String? note,
  }) {
    return _client.postJson(
      '/checkins',
      body: {
        'feeling': feeling,
        'answers': answers,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> listSymptoms({
    String? patientId,
    int page = 1,
    int limit = 20,
  }) {
    return _client.getJson(
      '/symptoms',
      query: {
        if (patientId != null) 'patient_id': patientId,
        'page': '$page',
        'limit': '$limit',
      },
    );
  }

  Future<Map<String, dynamic>> logSymptom({
    required List<String> symptoms,
    required String severity,
    String? note,
    String? readingId,
  }) {
    return _client.postJson(
      '/symptoms',
      body: {
        'symptoms': symptoms,
        'severity': severity,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (readingId != null) 'reading_id': readingId,
      },
    );
  }

  Future<Map<String, dynamic>> getLifestyleSummary({String? patientId}) {
    return _client.getJson(
      '/lifestyle',
      query: {
        if (patientId != null) 'patient_id': patientId,
      },
    );
  }

  Future<Map<String, dynamic>> logMeal({
    required String mealType,
    required String items,
    String? carbs,
    double? hydrationLiters,
  }) {
    return _client.postJson(
      '/lifestyle/meals',
      body: {
        'meal_type': mealType,
        'items': items.trim(),
        if (carbs != null && carbs.trim().isNotEmpty) 'carbs': carbs.trim(),
        if (hydrationLiters != null) 'hydration_liters': hydrationLiters,
      },
    );
  }

  Future<Map<String, dynamic>> logActivity({
    required String activityName,
    required int durationMin,
    String intensity = 'Moderate',
    double? sleepHours,
  }) {
    return _client.postJson(
      '/lifestyle/activity',
      body: {
        'activity_name': activityName.trim(),
        'duration_min': durationMin,
        'intensity': intensity,
        if (sleepHours != null) 'sleep_hours': sleepHours,
      },
    );
  }

  Future<Map<String, dynamic>> listAlerts({
    String? patientId,
    String? severity,
    int page = 1,
    int limit = 20,
  }) {
    return _client.getJson(
      '/alerts',
      query: {
        if (patientId != null) 'patient_id': patientId,
        if (severity != null) 'severity': severity,
        'page': '$page',
        'limit': '$limit',
      },
    );
  }

  Future<Map<String, dynamic>> dismissAlert(String alertId) =>
      _client.postJson('/alerts/$alertId/dismiss', body: const {});

  Future<Map<String, dynamic>> listNotifications({int page = 1, int limit = 20}) {
    return _client.getJson(
      '/notifications',
      query: {'page': '$page', 'limit': '$limit'},
    );
  }

  Future<Map<String, dynamic>> markAllNotificationsRead() =>
      _client.postJson('/notifications/read-all', body: const {});

  Future<Map<String, dynamic>> getReports({
    required String patientId,
    String range = 'weekly',
    String vitalType = 'glucose',
  }) {
    return _client.getJson(
      '/patients/$patientId/reports',
      query: {'range': range, 'vital_type': vitalType},
    );
  }

  Future<Map<String, dynamic>> createReportExport({
    required String patientId,
    String range = 'weekly',
    String format = 'pdf',
  }) {
    return _client.postJson(
      '/patients/$patientId/reports/export',
      body: {'range': range, 'format': format},
    );
  }

  Future<Map<String, dynamic>> getRewards() => _client.getJson('/rewards');

  Future<Map<String, dynamic>> redeemReward(String offerId) =>
      _client.postJson('/rewards/redeem', body: {'offer_id': offerId});

  Future<Map<String, dynamic>> sendAiChat(String message) =>
      _client.postJson('/ai/chat', body: {'message': message.trim()});

  Future<Map<String, dynamic>> getAiHistory({int page = 1, int limit = 30}) =>
      _client.getJson(
        '/ai/history',
        query: {'page': '$page', 'limit': '$limit'},
      );
}
