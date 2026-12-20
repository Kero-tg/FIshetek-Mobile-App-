import 'api_client.dart';

class LinksApi {
  final ApiClient _client;

  LinksApi(this._client);

  Future<Map<String, dynamic>> requestLink(String code) =>
      _client.postJson('/links/request', body: {'code': code.trim()});

  Future<Map<String, dynamic>> listPendingRequests({int page = 1, int limit = 20}) {
    return _client.getJson(
      '/links/requests',
      query: {'page': '$page', 'limit': '$limit'},
    );
  }

  Future<Map<String, dynamic>> respondToRequest({
    required String requestId,
    required bool approve,
  }) {
    return _client.postJson(
      '/links/requests/$requestId/respond',
      body: {'approve': approve},
    );
  }

  Future<Map<String, dynamic>> getSharingPermissions() =>
      _client.getJson('/sharing/permissions');

  Future<Map<String, dynamic>> updateSharingPermissions({
    String? linkId,
    bool? emergencyAlertsAutoShare,
    Map<String, String>? permissions,
  }) {
    return _client.patchJson(
      '/sharing/permissions',
      body: {
        if (linkId != null) 'link_id': linkId,
        if (emergencyAlertsAutoShare != null)
          'emergency_alerts_auto_share': emergencyAlertsAutoShare,
        if (permissions != null && permissions.isNotEmpty)
          'permissions': permissions,
      },
    );
  }

  Future<Map<String, dynamic>> revokeLink(String linkId) =>
      _client.deleteJson('/links/$linkId');

  Future<Map<String, dynamic>> listCaregiverPatients({
    int page = 1,
    int limit = 20,
  }) {
    return _client.getJson(
      '/caregiver/patients',
      query: {'page': '$page', 'limit': '$limit'},
    );
  }
}
