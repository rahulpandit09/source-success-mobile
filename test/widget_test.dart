import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/app.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/storage/token_manager.dart';

import 'helpers/mock_http_adapter.dart';

Widget buildTestApp({MockHttpClientAdapter? adapter}) {
  final storage = InMemorySecureStorage();
  final tokenManager = TokenManager(storage: storage);
  const config = AppConfig(
    apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
    allowInsecureHttp: true,
  );
  final client = ApiClient(
    config: config,
    tokenManager: tokenManager,
    httpClientAdapter:
        adapter ??
        MockHttpClientAdapter(
          (_) async => MockHttpClientAdapter.envelope(data: null),
        ),
  );

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      secureStorageProvider.overrideWithValue(storage),
      tokenManagerProvider.overrideWithValue(tokenManager),
      apiClientProvider.overrideWithValue(client),
    ],
    child: const MyApp(),
  );
}

void main() {
  testWidgets('Login screen renders correctly', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('LOG IN'), findsOneWidget);
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.text('Username, email, mobile or Student ID'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Empty login form shows validation errors', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    final loginButton = find.text('LOG IN');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Please enter your username, email, mobile number, or Student ID',
      ),
      findsOneWidget,
    );
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Password visibility can be toggled', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets(
    'Login form configures AutofillGroup and credential autofillHints',
    (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(AutofillGroup), findsOneWidget);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields.length, 2);
      expect(
        fields[0].autofillHints,
        containsAll([AutofillHints.username, AutofillHints.email]),
      );
      expect(fields[1].autofillHints, contains(AutofillHints.password));
    },
  );

  testWidgets(
    'Login form configures AutofillGroup and credential autofillHints',
    (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(AutofillGroup), findsOneWidget);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields.length, 2);
      expect(
        fields[0].autofillHints,
        containsAll([AutofillHints.username, AutofillHints.email]),
      );
      expect(fields[1].autofillHints, contains(AutofillHints.password));
    },
  );
}
