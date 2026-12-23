import 'package:fis7etk_mobile_app/screens/auth/screens.dart';
import 'package:fis7etk_mobile_app/widgets/google_sign_in_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EmailOtpScreen validates, submits OTP, and navigates cleanly', (tester) async {
    String? verifiedCode;
    var resent = false;

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/role': (_) => const Scaffold(body: Text('Role Selection Page')),
        },
        home: EmailOtpScreen(
          targetEmail: 'sara@example.com',
          description: 'Enter the 6-digit verification code sent to sara@example.com',
          onResend: () async {
            resent = true;
          },
          onVerify: (code) async {
            verifiedCode = code;
            return '/role';
          },
        ),
      ),
    );

    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsNothing);

    await tester.tap(find.text('Verify'));
    await tester.pump();
    expect(find.text('Enter the 6-digit verification code.'), findsOneWidget);

    await tester.tap(find.text('Resend Code'));
    await tester.pumpAndSettle();
    expect(resent, isTrue);

    await tester.enterText(find.byType(TextField), '654321');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(verifiedCode, '654321');
    expect(find.text('Role Selection Page'), findsOneWidget);
  });
}
