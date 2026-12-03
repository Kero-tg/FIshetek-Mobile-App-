// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fis7etk_mobile_app/alerts_screen.dart';
import 'package:fis7etk_mobile_app/main.dart';
import 'package:fis7etk_mobile_app/my_patients_screen.dart';

void main() {
  testWidgets('App launches on splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const FiS7etkApp());
    await tester.pump();
    expect(find.text('FiS7etk'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Track your health'), findsOneWidget);
  });

  testWidgets('AlertsScreen displays alerts and filters by tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AlertsScreen()));

    expect(find.text('FiS7etk Care'), findsOneWidget);
    expect(find.text('Critical: High reading'), findsOneWidget);
    expect(find.text('Missed medication'), findsOneWidget);
    expect(find.text('Reading logged'), findsOneWidget);

    await tester.tap(find.text('Critical'));
    await tester.pump();

    expect(find.text('Critical: High reading'), findsOneWidget);
    expect(find.text('Missed medication'), findsNothing);
    expect(find.text('Reading logged'), findsNothing);

    await tester.tap(find.text('Reminders'));
    await tester.pump();

    expect(find.text('Critical: High reading'), findsNothing);
    expect(find.text('Missed medication'), findsOneWidget);
    expect(find.text('Reading logged'), findsOneWidget);
  });

  testWidgets('MyPatientsScreen displays patients and filters search', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MyPatientsScreen()));

    expect(find.text('My patients'), findsOneWidget);
    expect(find.text('John Smith'), findsOneWidget);
    expect(find.text('María Lopez'), findsOneWidget);
    expect(find.text('Robert Wilson'), findsOneWidget);
    expect(find.text('Emily Patel'), findsOneWidget);
    expect(find.text('Needs attention'), findsOneWidget);
    expect(find.text('Stable'), findsNWidgets(3));
    expect(find.text('Request access'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'María');
    await tester.pump();

    expect(find.text('María Lopez'), findsOneWidget);
    expect(find.text('John Smith'), findsNothing);
  });
}
