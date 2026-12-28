import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/app.dart';

void main() {
  testWidgets('Login screen renders correctly', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('LOG IN'), findsOneWidget);
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Empty login form shows validation errors', (tester) async {
    await tester.pumpWidget(const MyApp());

    final loginButton = find.text('LOG IN');

    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your mobile number'), findsOneWidget);

    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Password visibility can be toggled', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byTooltip('Show password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Hide password'), findsOneWidget);
  });
}
