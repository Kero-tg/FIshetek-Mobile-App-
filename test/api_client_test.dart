import 'dart:convert';

import 'package:fis7etk_mobile_app/services/api_client.dart';
import 'package:fis7etk_mobile_app/services/api_exception.dart';
import 'package:fis7etk_mobile_app/services/api_mappers.dart';
import 'package:fis7etk_mobile_app/services/auth_api.dart';
import 'package:fis7etk_mobile_app/services/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiMappers', () {
    test('maps UI condition, gender, diabetes type, and permissions to API enums', () {
      expect(ApiMappers.genderToApi('Prefer not to say'), 'Unspecified');
      expect(ApiMappers.genderToUi('Unspecified'), 'Prefer not to say');
      expect(ApiMappers.conditionToApi('Heart failure'), 'HeartFailure');
      expect(ApiMappers.conditionToUi('HeartFailure'), 'Heart failure');
      expect(ApiMappers.diabetesTypeToApi('Type 1 Diabetes'), 'Type 1');
      expect(ApiMappers.diabetesTypeToUi('Type 2'), 'Type 2 Diabetes');
      expect(ApiMappers.activityIntensityToApi('Light'), 'Low');
      expect(ApiMappers.activityIntensityToApi('Intense'), 'High');
      expect(ApiMappers.reportRangeToApi('7 days'), 'weekly');
      expect(ApiMappers.reportRangeToApi('30 days'), 'monthly');
      expect(ApiMappers.reportRangeToApi('3 months'), 'quarterly');
      expect(ApiMappers.timeTo24Hour('8:05 PM'), '20:05');
      expect(ApiMappers.timeTo24Hour('12:30 AM'), '00:30');

      final uiPerms = ApiMappers.permissionsToUi({
        'glucose_readings': 'Allowed',
        'reports_and_ai': 'Ask first',
      });
      expect(uiPerms['Glucose readings'], 'Allowed');
      expect(uiPerms['Reports & AI insights'], 'Ask first');
      expect(
        ApiMappers.permissionsToApi({'Glucose readings': 'Not shared'}),
        {'glucose_readings': 'Not shared'},
      );
    });
  });

  group('ApiClient & AuthApi', () {
    test('attaches Bearer token and refreshes once on HTTP 401 before retrying', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeTokens(
        const TokenPair(accessToken: 'expired-access', refreshToken: 'old-refresh'),
      );

      var refreshCalls = 0;
      var protectedCalls = 0;

      final mockHttp = MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh')) {
          refreshCalls++;
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['refresh_token'], 'old-refresh');
          return http.Response(
            jsonEncode({
              'access_token': 'fresh-access',
              'refresh_token': 'fresh-refresh',
            }),
            200,
          );
        }

        if (req.url.path.endsWith('/auth/me')) {
          protectedCalls++;
          if (req.headers['Authorization'] == 'Bearer expired-access') {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 'UNAUTHORIZED',
                  'message': 'Token expired',
                  'details': [],
                },
              }),
              401,
            );
          }
          expect(req.headers['Authorization'], 'Bearer fresh-access');
          return http.Response(
            jsonEncode({
              'role': 'Patient',
              'user': {'id': 'u1', 'full_name': 'Ahmed', 'email': 'a@b.com'},
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStorage: storage,
        baseUrlProvider: () => 'http://localhost:3000/api/v1',
      );
      final auth = AuthApi(client);

      final me = await auth.getMe();
      expect(me['role'], 'Patient');
      expect(refreshCalls, 1);
      expect(protectedCalls, 2);
      final updatedTokens = await storage.readTokens();
      expect(updatedTokens?.accessToken, 'fresh-access');
      expect(updatedTokens?.refreshToken, 'fresh-refresh');
    });

    test('parses structured backend ApiException error envelope', () async {
      final mockHttp = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'CONSENT_DENIED',
              'message': 'Access to reports_and_ai is not permitted',
              'details': [
                {'field': 'reports_and_ai', 'issue': 'Ask first treats access as blocked'},
              ],
            },
          }),
          403,
        );
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStorage: InMemoryTokenStorage(),
        baseUrlProvider: () => 'http://localhost:3000/api/v1',
      );

      await expectLater(
        () => client.getJson('/patients/123/reports', auth: false),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'CONSENT_DENIED')
              .having((e) => e.isConsentDenied, 'isConsentDenied', true),
        ),
      );
    });

    test('login awaits email OTP and verifyLoginOtp persists issued tokens', () async {
      final storage = InMemoryTokenStorage();
      final mockHttp = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'otp_required': true,
              'email': 'ahmed@example.com',
              'expires_in_seconds': 600,
              'message': 'Verification code sent to your email.',
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/auth/login/verify-otp')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['email'], 'ahmed@example.com');
          expect(body['code'], '123456');
          return http.Response(
            jsonEncode({
              'user': {'id': 'u1', 'email': 'ahmed@example.com'},
              'access_token': 'otp-access',
              'refresh_token': 'otp-refresh',
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStorage: storage,
        baseUrlProvider: () => 'http://localhost:3000/api/v1',
      );
      final auth = AuthApi(client);

      final step1 = await auth.login(
        email: 'ahmed@example.com',
        password: 'StrongPassword123',
      );
      expect(step1['otp_required'], true);
      expect(await storage.readTokens(), isNull);

      final step2 = await auth.verifyLoginOtp(
        email: 'ahmed@example.com',
        code: '123456',
      );
      expect(step2['access_token'], 'otp-access');
      final tokens = await storage.readTokens();
      expect(tokens?.accessToken, 'otp-access');
      expect(tokens?.refreshToken, 'otp-refresh');
    });

    test('register awaits email OTP and verifyRegisterOtp persists issued tokens', () async {
      final storage = InMemoryTokenStorage();
      final mockHttp = MockClient((req) async {
        if (req.url.path.endsWith('/auth/register')) {
          return http.Response(
            jsonEncode({
              'otp_required': true,
              'email': 'sara@example.com',
              'expires_in_seconds': 600,
              'message': 'Verification code sent to your email.',
            }),
            201,
          );
        }
        if (req.url.path.endsWith('/auth/register/verify-otp')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['email'], 'sara@example.com');
          expect(body['code'], '654321');
          return http.Response(
            jsonEncode({
              'user': {'id': 'u2', 'email': 'sara@example.com', 'full_name': 'Sara'},
              'access_token': 'reg-otp-access',
              'refresh_token': 'reg-otp-refresh',
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStorage: storage,
        baseUrlProvider: () => 'http://localhost:3000/api/v1',
      );
      final auth = AuthApi(client);

      final regStep = await auth.register(
        fullName: 'Sara',
        email: 'sara@example.com',
        password: 'StrongPassword123',
      );
      expect(regStep['otp_required'], true);
      expect(await storage.readTokens(), isNull);

      final verifyStep = await auth.verifyRegisterOtp(
        email: 'sara@example.com',
        code: '654321',
      );
      expect(verifyStep['access_token'], 'reg-otp-access');
      final tokens = await storage.readTokens();
      expect(tokens?.accessToken, 'reg-otp-access');
      expect(tokens?.refreshToken, 'reg-otp-refresh');
    });
  });
}
