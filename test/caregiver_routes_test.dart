import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fis7etk_mobile_app/main.dart';

void main() {
  testWidgets('Caregiver routes and tabs render without layout errors', (WidgetTester tester) async {
    await tester.pumpWidget(const FiS7etkApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    for (final route in [
      '/caregiver-link',
      '/caregiver-home',
      '/caregiver-patients',
      '/caregiver-patient',
      '/caregiver-alerts',
      '/request-declined',
    ]) {
      nav.pushNamed(route);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Route $route threw an exception');

      if (route == '/caregiver-home') {
        expect(find.text('Latest reading'), findsOneWidget);
        await tester.tap(find.text('Alerts').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Alerts tab threw an exception');
        expect(find.text('Stay informed. Take action when it matters.'), findsOneWidget);

        await tester.tap(find.text('Reports').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Reports tab threw an exception');

        await tester.tap(find.text('Profile').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Profile tab threw an exception');
      }
    }
  });
}
