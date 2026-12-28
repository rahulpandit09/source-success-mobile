import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';

import 'helpers/mock_http_adapter.dart';
import 'widget_test.dart';

Future<void> openForgotPassword(
  WidgetTester tester, {
  MockHttpClientAdapter? adapter,
}) async {
  await tester.pumpWidget(buildTestApp(adapter: adapter));
  await tester.pumpAndSettle();

  final forgotButton = find.text('Forgot password?');
  await tester.ensureVisible(forgotButton);
  await tester.tap(forgotButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Forgot password screen opens from login', (tester) async {
    await openForgotPassword(tester);

    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('SEND RESET INSTRUCTIONS'), findsOneWidget);
    expect(find.text('Back to login'), findsOneWidget);
  });

  testWidgets('Empty email shows validation error', (tester) async {
    await openForgotPassword(tester);

    await tester.tap(find.text('SEND RESET INSTRUCTIONS'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please enter your registered email address'),
      findsOneWidget,
    );
  });

  testWidgets('Invalid email shows validation error', (tester) async {
    await openForgotPassword(tester);

    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.ensureVisible(find.text('SEND RESET INSTRUCTIONS'));
    await tester.tap(find.text('SEND RESET INSTRUCTIONS'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('Valid email submits to backend forgot-password API', (
    tester,
  ) async {
    final adapter = MockHttpClientAdapter((options) async {
      if (options.path == ApiEndpoints.forgotPassword) {
        return MockHttpClientAdapter.envelope(
          message: 'Reset instructions sent to your email.',
          data: null,
        );
      }
      return MockHttpClientAdapter.envelope(data: null);
    });

    await openForgotPassword(tester, adapter: adapter);

    await tester.enterText(find.byType(TextFormField), 'student@example.com');
    await tester.ensureVisible(find.text('SEND RESET INSTRUCTIONS'));
    await tester.tap(find.text('SEND RESET INSTRUCTIONS'));
    await tester.pumpAndSettle();

    expect(find.text('Reset instructions sent to your email.'), findsOneWidget);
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
