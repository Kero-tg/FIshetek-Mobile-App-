import 'api_client.dart';

class DoctorApi {
  final ApiClient _client;

  DoctorApi(this._client);

  Future<Map<String, dynamic>> listPatients({
    String? search,
    int page = 1,
    int limit = 30,
  }) {
    return _client.getJson(
      '/doctor/patients',
      query: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': '$page',
        'limit': '$limit',
      },
    );
  }

  Future<Map<String, dynamic>> getPatientPlan(String patientId) =>
      _client.getJson('/patients/$patientId/plan');

  Future<Map<String, dynamic>> updatePatientPlan({
    required String patientId,
    Map<String, dynamic>? thresholds,
    bool? checkinRequired,
    bool? notifyCaregiver,
    double? fluidLimitLiters,
    String? planNotes,
    List<String>? followUpTasks,
  }) {
    return _client.putJson(
      '/patients/$patientId/plan',
      body: {
        if (thresholds != null && thresholds.isNotEmpty) 'thresholds': thresholds,
        if (checkinRequired != null) 'checkin_required': checkinRequired,
        if (notifyCaregiver != null) 'notify_caregiver': notifyCaregiver,
        if (fluidLimitLiters != null) 'fluid_limit_liters': fluidLimitLiters,
        if (planNotes != null) 'plan_notes': planNotes,
        if (followUpTasks != null) 'follow_up_tasks': followUpTasks,
      },
    );
  }

  Future<Map<String, dynamic>> createPatientMedication({
    required String patientId,
    required String name,
    required String dose,
    required String form,
    required String repeatRule,
    required List<String> timesJson,
    bool reminderEnabled = true,
  }) {
    return _client.postJson(
      '/patients/$patientId/medications',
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

  Future<Map<String, dynamic>> updatePatientMedication({
    required String patientId,
    required String medicationId,
    String? name,
    String? dose,
    String? form,
    String? repeatRule,
    List<String>? timesJson,
    bool? reminderEnabled,
    bool? isActive,
  }) {
    return _client.putJson(
      '/patients/$patientId/medications/$medicationId',
      body: {
        if (name != null) 'name': name.trim(),
        if (dose != null) 'dose': dose.trim(),
        if (form != null) 'form': form,
        if (repeatRule != null) 'repeat_rule': repeatRule,
        if (timesJson != null) 'times_json': timesJson,
        if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
        if (isActive != null) 'is_active': isActive,
      },
    );
  }
}
