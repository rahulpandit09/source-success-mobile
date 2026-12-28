import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/app.dart';

void main() {
  testWidgets('Create account opens registration screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    final createButton = find.text('CREATE ACCOUNT');

    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('REGISTER'), findsOneWidget);
  });

  testWidgets('Registration form validates required fields', (tester) async {
    await tester.pumpWidget(const MyApp());

    final createButton = find.text('CREATE ACCOUNT');

    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    final registerButton = find.text('REGISTER');

    await tester.ensureVisible(registerButton);
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name'), findsOneWidget);

    expect(find.text('Please enter your mobile number'), findsOneWidget);

    expect(find.text('Please enter your email'), findsOneWidget);

    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Registration can navigate back to login', (tester) async {
    await tester.pumpWidget(const MyApp());

    final createButton = find.text('CREATE ACCOUNT');

    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    final loginLink = find.text('Already have an account? Log in');

    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
