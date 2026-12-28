import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';

import 'helpers/mock_http_adapter.dart';
import 'widget_test.dart';

MockHttpClientAdapter _locationAndRegisterAdapter({
  int registerStatus = 201,
  bool registerSuccess = true,
  String registerMessage = 'Student registered',
}) {
  return MockHttpClientAdapter((options) async {
    if (options.path == ApiEndpoints.locationStates) {
      return MockHttpClientAdapter.envelope(
        data: [
          {'code': 'BR', 'name': 'Bihar', 'type': 'STATE'},
          {'code': 'KA', 'name': 'Karnataka', 'type': 'STATE'},
        ],
      );
    }
    if (options.path == ApiEndpoints.locationDistricts) {
      final state = options.queryParameters['state'];
      if (state == 'Bihar') {
        return MockHttpClientAdapter.envelope(
          data: {
            'state': {'code': 'BR', 'name': 'Bihar', 'type': 'STATE'},
            'districts': ['Patna', 'Gaya'],
          },
        );
      }
      return MockHttpClientAdapter.envelope(
        data: {
          'state': {'code': 'KA', 'name': 'Karnataka', 'type': 'STATE'},
          'districts': ['Bengaluru Urban', 'Mysuru'],
        },
      );
    }
    if (options.path == ApiEndpoints.register) {
      if (!registerSuccess) {
        return MockHttpClientAdapter.envelope(
          success: false,
          message: registerMessage,
          statusCode: registerStatus,
        );
      }
      return MockHttpClientAdapter.envelope(
        statusCode: 201,
        message: registerMessage,
        data: {
          'id': '00000000-0000-4000-8000-000000000200',
          'full_name': 'Asha Student',
          'mobile_number': '9876543210',
          'email': 'asha@example.com',
          'username': null,
          'student_id': 'SSC-2026-0001',
          'state': 'Bihar',
          'district': 'Patna',
          'profile_image_url': null,
          'account_type': 'STUDENT',
          'roles': ['STUDENT'],
          'is_active': true,
          'is_deleted': false,
          'must_change_password': false,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
          'created_by': null,
        },
      );
    }
    return MockHttpClientAdapter.envelope(data: null);
  });
}

void main() {
  testWidgets('Create account opens registration screen and loads states', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(adapter: _locationAndRegisterAdapter()),
    );
    await tester.pumpAndSettle();

    final createButton = find.text('CREATE ACCOUNT');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email (optional)'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('REGISTER'), findsOneWidget);
  });

  testWidgets('Registration form validates required fields', (tester) async {
    await tester.pumpWidget(
      buildTestApp(adapter: _locationAndRegisterAdapter()),
    );
    await tester.pumpAndSettle();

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
    expect(find.text('Please select your state'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });

  testWidgets(
    'Registration loads districts dynamically and resets on state change',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(adapter: _locationAndRegisterAdapter()),
      );
      await tester.pumpAndSettle();

      final createButton = find.text('CREATE ACCOUNT');
      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      // Select Bihar -> Patna.
      final stateDropdown = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(stateDropdown);
      await tester.tap(stateDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bihar').last);
      await tester.pumpAndSettle();

      final districtDropdown = find
          .byType(DropdownButtonFormField<String>)
          .last;
      await tester.ensureVisible(districtDropdown);
      await tester.tap(districtDropdown);
      await tester.pumpAndSettle();
      expect(find.text('Patna'), findsWidgets);
      await tester.tap(find.text('Patna').last);
      await tester.pumpAndSettle();

      // Change state to Karnataka -> district resets.
      await tester.ensureVisible(stateDropdown);
      await tester.tap(stateDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Karnataka').last);
      await tester.pumpAndSettle();

      expect(find.text('Patna'), findsNothing);
    },
  );

  testWidgets('Registration can navigate back to login', (tester) async {
    await tester.pumpWidget(
      buildTestApp(adapter: _locationAndRegisterAdapter()),
    );
    await tester.pumpAndSettle();

    final createButton = find.text('CREATE ACCOUNT');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    final loginLink = find.text('Already have an account? Log in');
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
