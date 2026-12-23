import 'api_client.dart';
import 'token_storage.dart';

class AuthApi {
  final ApiClient _client;

  AuthApi(this._client);

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final res = await _client.postJson(
      '/auth/register',
      auth: false,
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    await _saveTokensFromResponse(res);
    return res;
  }

  Future<Map<String, dynamic>> verifyRegisterOtp({
    required String email,
    required String code,
  }) async {
    final res = await _client.postJson(
      '/auth/register/verify-otp',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );
    await _saveTokensFromResponse(res);
    return res;
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await _client.postJson(
      '/auth/login',
      auth: false,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    await _saveTokensFromResponse(res);
    return res;
  }

  Future<Map<String, dynamic>> verifyLoginOtp({
    required String email,
    required String code,
  }) async {
    final res = await _client.postJson(
      '/auth/login/verify-otp',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
      },
    );
    await _saveTokensFromResponse(res);
    return res;
  }

  Future<Map<String, dynamic>> googleLogin({required String idToken}) async {
    final res = await _client.postJson(
      '/auth/google',
      auth: false,
      body: {'id_token': idToken.trim()},
    );
    await _saveTokensFromResponse(res);
    return res;
  }

  Future<void> logout() async {
    final current = await _client.tokenStorage.readTokens();
    try {
      if (current != null && current.refreshToken.isNotEmpty) {
        await _client.postJson(
          '/auth/logout',
          body: {'refresh_token': current.refreshToken},
        );
      }
    } finally {
      await _client.tokenStorage.clearTokens();
    }
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) {
    return _client.postJson(
      '/auth/forgot-password',
      auth: false,
      body: {'email': email.trim()},
    );
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return _client.postJson(
      '/auth/reset-password',
      auth: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'new_password': newPassword,
      },
    );
  }

  Future<Map<String, dynamic>> getMe() => _client.getJson('/auth/me');

  Future<Map<String, dynamic>> setRole(String role) =>
      _client.postJson('/users/role', body: {'role': role});

  Future<Map<String, dynamic>> updatePreferences({
    String? language,
    String? timezone,
  }) {
    return _client.patchJson(
      '/users/preferences',
      body: {
        if (language != null) 'language': language,
        if (timezone != null) 'timezone': timezone,
      },
    );
  }

  Future<Map<String, dynamic>> upsertPatientProfile({
    required String fullName,
    required String dob,
    String? gender,
    required double heightCm,
    required double weightKg,
    String? emergencyContact,
    int? pefPersonalBest,
  }) {
    return _client.putJson(
      '/patients/profile',
      body: {
        'full_name': fullName.trim(),
        'dob': dob.trim(),
        if (gender != null) 'gender': gender,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        if (emergencyContact != null && emergencyContact.trim().isNotEmpty)
          'emergency_contact': emergencyContact.trim(),
        if (pefPersonalBest != null) 'pef_personal_best': pefPersonalBest,
      },
    );
  }

  Future<Map<String, dynamic>> updatePatientConditions({
    required List<String> conditions,
    String? diabetesType,
  }) {
    return _client.putJson(
      '/patients/conditions',
      body: {
        'conditions': conditions,
        'diabetes_type': diabetesType,
      },
    );
  }

  Future<Map<String, dynamic>> upsertCaregiverProfile({
    required String fullName,
    required String phone,
    required String relationship,
  }) {
    return _client.putJson(
      '/caregivers/profile',
      body: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'relationship': relationship.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> upsertDoctorProfile({
    required String fullName,
    required String phone,
    required String specialtyClinic,
    required String licenseNumber,
  }) {
    return _client.putJson(
      '/doctors/profile',
      body: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'specialty_clinic': specialtyClinic.trim(),
        'license_number': licenseNumber.trim(),
      },
    );
  }

  Future<void> _saveTokensFromResponse(Map<String, dynamic> res) async {
    final access = res['access_token']?.toString();
    final refresh = res['refresh_token']?.toString();
    if (access != null &&
        access.isNotEmpty &&
        refresh != null &&
        refresh.isNotEmpty) {
      await _client.tokenStorage.writeTokens(
        TokenPair(accessToken: access, refreshToken: refresh),
      );
    }
  }
}
