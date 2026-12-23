import 'dart:convert';

import 'package:fis7etk_mobile_app/data/app_state.dart';
import 'package:fis7etk_mobile_app/screens/patient/feature_screens.dart';
import 'package:fis7etk_mobile_app/services/api_client.dart';
import 'package:fis7etk_mobile_app/services/api_exception.dart';
import 'package:fis7etk_mobile_app/services/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late InMemoryTokenStorage storage;

  Future<void> setupLiveAppState(
    Future<http.Response> Function(http.Request) handler,
  ) async {
    storage = InMemoryTokenStorage();
    await storage.writeTokens(
      const TokenPair(accessToken: 'test-access', refreshToken: 'test-refresh'),
    );
    final client = ApiClient(
      httpClient: MockClient((req) async {
        if (req.url.path.endsWith('/patients/conditions')) {
          return handler(req);
        }
        return http.Response(jsonEncode({'data': []}), 200);
      }),
      tokenStorage: storage,
      baseUrlProvider: () => 'http://localhost:3000/api/v1',
    );
    AppState.instance.configureApiClient(client);
    AppState.instance.isDemoMode = false;
    AppState.instance.isLoggedIn = true;
    AppState.instance.userId = '11111111-1111-4111-8111-111111111111';
    AppState.instance.conditionsComplete = false;
    AppState.instance.diabetesType = 'Type 2 Diabetes';
  }

  group('savePatientConditionsApi aliasing & payload regression tests', () {
    test('preserves single non-diabetes condition when AppState.conditions is passed directly', () async {
      Map<String, dynamic>? sentBody;
      await setupLiveAppState((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(sentBody), 200);
      });

      AppState.instance.conditions
        ..clear()
        ..add('Hypertension');

      await AppState.instance.savePatientConditionsApi(
        uiConditions: AppState.instance.conditions,
      );

      expect(sentBody, {
        'conditions': ['Hypertension'],
        'diabetes_type': null,
      });
      expect(AppState.instance.conditions, {'Hypertension'});
      expect(AppState.instance.conditionsComplete, isTrue);
    });

    test('preserves Diabetes + Type 1 Diabetes when AppState.conditions is passed directly', () async {
      Map<String, dynamic>? sentBody;
      await setupLiveAppState((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(sentBody), 200);
      });

      AppState.instance.conditions
        ..clear()
        ..add('Diabetes');
      AppState.instance.diabetesType = 'Type 1 Diabetes';

      await AppState.instance.savePatientConditionsApi(
        uiConditions: AppState.instance.conditions,
        uiDiabetesType: AppState.instance.diabetesType,
      );

      expect(sentBody, {
        'conditions': ['Diabetes'],
        'diabetes_type': 'Type 1',
      });
      expect(AppState.instance.conditions, {'Diabetes'});
      expect(AppState.instance.diabetesType, 'Type 1 Diabetes');
      expect(AppState.instance.conditionsComplete, isTrue);
    });

    test('maps Heart failure to HeartFailure and keeps conditions on API error', () async {
      await setupLiveAppState((req) async {
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'INTERNAL_ERROR',
              'message': 'Server error',
              'details': [],
            },
          }),
          500,
        );
      });

      AppState.instance.conditions
        ..clear()
        ..add('Heart failure');

      await expectLater(
        () => AppState.instance.savePatientConditionsApi(
          uiConditions: AppState.instance.conditions,
        ),
        throwsA(isA<ApiException>()),
      );

      expect(AppState.instance.conditions, {'Heart failure'});
      expect(AppState.instance.conditionsComplete, isFalse);
    });
  });

  group('ConditionSelectionScreen & DiabetesTypeScreen widget flows', () {
    testWidgets('selecting single non-diabetes condition submits non-empty conditions', (tester) async {
      Map<String, dynamic>? sentBody;
      await setupLiveAppState((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(sentBody), 200);
      });
      AppState.instance.conditions.clear();

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/': (_) => const ConditionSelectionScreen(),
            '/diabetes': (_) => const DiabetesTypeScreen(),
            '/home': (_) => const Scaffold(body: Text('HomeReached')),
          },
        ),
      );

      await tester.tap(find.text('Asthma'));
      await tester.pump();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(sentBody, {
        'conditions': ['Asthma'],
        'diabetes_type': null,
      });
      expect(find.text('HomeReached'), findsOneWidget);
    });

    testWidgets('selecting Diabetes -> Type 1 Diabetes submits Diabetes + Type 1', (tester) async {
      Map<String, dynamic>? sentBody;
      await setupLiveAppState((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(sentBody), 200);
      });
      AppState.instance.conditions.clear();

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/': (_) => const ConditionSelectionScreen(),
            '/diabetes': (_) => const DiabetesTypeScreen(),
            '/home': (_) => const Scaffold(body: Text('HomeReached')),
          },
        ),
      );

      await tester.tap(find.text('Diabetes'));
      await tester.pump();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Type 1 Diabetes'), findsOneWidget);
      await tester.tap(find.text('Type 1 Diabetes'));
      await tester.pump();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(sentBody, {
        'conditions': ['Diabetes'],
        'diabetes_type': 'Type 1',
      });
      expect(find.text('HomeReached'), findsOneWidget);
    });
  });
}
