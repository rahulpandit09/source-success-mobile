import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/app.dart';

Future<void> openForgotPassword(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());

  final forgotButton = find.text('Forgot password?');

  await tester.ensureVisible(forgotButton);
  await tester.tap(forgotButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Forgot password screen opens from login', (tester) async {
    await openForgotPassword(tester);

    expect(find.text('Forgot password?'), findsOneWidget);

    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('SEND OTP'), findsOneWidget);
    expect(find.text('Back to login'), findsOneWidget);
  });

  testWidgets('Empty mobile number shows validation error', (tester) async {
    await openForgotPassword(tester);

    await tester.tap(find.text('SEND OTP'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your mobile number'), findsOneWidget);
  });

  testWidgets('Invalid mobile number shows validation error', (tester) async {
    await openForgotPassword(tester);

    await tester.enterText(find.byType(TextFormField), '12345');

    await tester.ensureVisible(find.text('SEND OTP'));
    await tester.tap(find.text('SEND OTP'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
  });

  testWidgets('Valid mobile number passes local validation', (tester) async {
    await openForgotPassword(tester);

    await tester.enterText(find.byType(TextFormField), '9876543210');

    await tester.ensureVisible(find.text('SEND OTP'));
    await tester.tap(find.text('SEND OTP'));
    await tester.pumpAndSettle();

    expect(
      find.text('Validation successful. OTP service is not connected yet.'),
      findsOneWidget,
    );
  });

  testWidgets('Back to login returns to login screen', (tester) async {
    await openForgotPassword(tester);

    final backButton = find.text('Back to login');

    await tester.ensureVisible(backButton);
    await tester.tap(backButton);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
