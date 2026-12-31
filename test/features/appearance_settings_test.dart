import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/app.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/routing/app_router.dart';
import 'package:my_first_app/core/routing/route_registry.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/core/theme/app_colors.dart';
import 'package:my_first_app/core/theme/app_theme.dart';
import 'package:my_first_app/core/theme/appearance_preferences.dart';
import 'package:my_first_app/core/theme/theme_controller.dart';
import 'package:my_first_app/core/theme/theme_preferences_repository.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';
import 'package:my_first_app/features/navigation/data/models/navigation_models.dart';
import 'package:my_first_app/features/navigation/providers/navigation_provider.dart';
import 'package:my_first_app/features/settings/presentation/appearance_settings_screen.dart';
import 'package:my_first_app/shared/widgets/app_text_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mock_http_adapter.dart';

class _TestAuthController extends AuthController {
  final AuthState _initial;

  _TestAuthController(this._initial);

  @override
  AuthState build() => _initial;
}

AuthState _authStateForRole(String role) {
  return AuthState(
    status: AuthStatus.authenticated,
    user: AuthUserSummary(
      id: 'user-$role',
      fullName: '$role User',
      mobileNumber: '9000000001',
      email: 'user@example.com',
      roles: [role],
    ),
    accessToken: 'token',
    roles: [role],
    permissions: const ['dashboard.view', 'courses.view'],
    navigation: const ResolvedNavigation(
      drawer: [
        ResolvedNavigationItem(
          id: 'd1',
          code: 'NAV_DASH',
          name: 'Dashboard',
          itemType: 'PAGE',
          kind: NavigationItemKind.page,
          route: '/dashboard',
          icon: 'home',
          sortOrder: 1,
        ),
      ],
      bottomNavigation: [
        ResolvedNavigationItem(
          id: 'b1',
          code: 'NAV_DASH',
          name: 'Dashboard',
          itemType: 'PAGE',
          kind: NavigationItemKind.page,
          route: '/dashboard',
          icon: 'home',
          sortOrder: 1,
        ),
        ResolvedNavigationItem(
          id: 'b2',
          code: 'NAV_PROFILE',
          name: 'Profile',
          itemType: 'PAGE',
          kind: NavigationItemKind.page,
          route: '/profile',
          icon: 'user',
          sortOrder: 2,
        ),
      ],
    ),
  );
}

Widget _buildMyAppWithSettings({
  required AuthState authState,
  required ThemePreferencesRepository themeRepo,
  AppearancePreferences? initialPrefs,
  void Function(WidgetRef ref)? onRef,
}) {
  final storage = InMemorySecureStorage();
  final tokenManager = TokenManager(storage: storage);
  const config = AppConfig(
    apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
    allowInsecureHttp: true,
  );
  final adapter = MockHttpClientAdapter((options) async {
    if (options.path == ApiEndpoints.users) {
      return MockHttpClientAdapter.envelope(
        data: {
          'items': const [],
          'total': 12,
          'page': 1,
          'page_size': 1,
          'total_pages': 1,
        },
      );
    }
    if (options.path == ApiEndpoints.sessions) {
      return MockHttpClientAdapter.envelope(data: const []);
    }
    return MockHttpClientAdapter.envelope(data: null);
  });
  final client = ApiClient(
    config: config,
    tokenManager: tokenManager,
    httpClientAdapter: adapter,
  );

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      secureStorageProvider.overrideWithValue(storage),
      tokenManagerProvider.overrideWithValue(tokenManager),
      apiClientProvider.overrideWithValue(client),
      themePreferencesRepositoryProvider.overrideWithValue(themeRepo),
      initialAppearancePreferencesProvider.overrideWithValue(
        initialPrefs ?? themeRepo.load(),
      ),
      authProvider.overrideWith(() => _TestAuthController(authState)),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        onRef?.call(ref);
        return const MyApp();
      },
    ),
  );
}

void main() {
  group('Appearance preferences & persistence', () {
    test('defaults to System Sync, Sapphire Blue, and Sans-Serif Normal', () {
      const defaults = AppearancePreferences.defaults;
      expect(defaults.themeMode, ThemeMode.system);
      expect(defaults.palette, CorporateColorPalette.sapphireBlue);
      expect(defaults.palette.primary, const Color(0xFF2563EB));
      expect(defaults.palette.darkAccent, const Color(0xFF1E40AF));
      expect(defaults.palette.lightAccent, const Color(0xFF60A5FA));
      expect(defaults.fontStyle, CorporateFontStyle.sansSerifNormal);
      expect(defaults.fontStyle.fontFamily, 'Inter');
      expect(defaults.isDefault, isTrue);
    });

    test('persists and restores preferences via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final repo = SharedPreferencesThemeRepository(sp);

      expect(repo.load(), AppearancePreferences.defaults);

      final container1 = ProviderContainer(
        overrides: [
          themePreferencesRepositoryProvider.overrideWithValue(repo),
          initialAppearancePreferencesProvider.overrideWithValue(repo.load()),
        ],
      );
      addTearDown(container1.dispose);

      final ctrl = container1.read(themeControllerProvider.notifier);
      await ctrl.setThemeMode(ThemeMode.dark);
      await ctrl.setPalette(CorporateColorPalette.amethystPurple);
      await ctrl.setFontStyle(CorporateFontStyle.classicSerif);

      // Simulate cold app restart reading from SharedPreferences.
      final repoRestarted = SharedPreferencesThemeRepository(
        await SharedPreferences.getInstance(),
      );
      final restored = repoRestarted.load();
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.palette, CorporateColorPalette.amethystPurple);
      expect(restored.fontStyle, CorporateFontStyle.classicSerif);
    });

    test(
      'handles invalid or unknown stored preference values safely',
      () async {
        SharedPreferences.setMockInitialValues({
          AppearanceStorageKeys.themeMode: 'neon_mode',
          AppearanceStorageKeys.palette: 'invalid_palette',
          AppearanceStorageKeys.fontStyle: 'unknown_font',
        });
        final repo = SharedPreferencesThemeRepository(
          await SharedPreferences.getInstance(),
        );

        final loaded = repo.load();
        expect(loaded, AppearancePreferences.defaults);
      },
    );

    test('builds light and dark ColorSchemes for all 4 corporate palettes', () {
      expect(CorporateColorPalette.values.length, 4);
      for (final palette in CorporateColorPalette.values) {
        final prefs = AppearancePreferences(
          themeMode: ThemeMode.system,
          palette: palette,
          fontStyle: CorporateFontStyle.sansSerifNormal,
        );
        final light = AppTheme.buildTheme(
          preferences: prefs,
          brightness: Brightness.light,
        );
        final dark = AppTheme.buildTheme(
          preferences: prefs,
          brightness: Brightness.dark,
        );

        expect(light.brightness, Brightness.light);
        expect(light.colorScheme.primary, palette.primary);
        expect(light.extension<AppThemeColors>()?.primary, palette.primary);

        expect(dark.brightness, Brightness.dark);
        expect(dark.colorScheme.primary, palette.lightAccent);
        expect(dark.extension<AppThemeColors>()?.primary, palette.lightAccent);
      }
    });

    test(
      'builds TextTheme for all 8 font styles with readable cursive fallback',
      () {
        expect(CorporateFontStyle.values.length, 8);
        for (final fontStyle in CorporateFontStyle.values) {
          final prefs = AppearancePreferences(
            themeMode: ThemeMode.light,
            palette: CorporateColorPalette.sapphireBlue,
            fontStyle: fontStyle,
          );
          final theme = AppTheme.buildTheme(
            preferences: prefs,
            brightness: Brightness.light,
          );
          expect(
            theme.textTheme.headlineSmall?.fontFamily,
            fontStyle.fontFamily,
          );
          expect(theme.textTheme.bodyMedium?.fontFamily, fontStyle.fontFamily);
          if (fontStyle == CorporateFontStyle.fluidCursive) {
            expect(theme.textTheme.bodySmall?.fontFamily, 'Inter');
            expect(theme.inputDecorationTheme.errorStyle?.fontFamily, 'Inter');
          }
        }
      },
    );
  });

  group('Common default access to Profile & Settings across all roles', () {
    test('RouteRegistry grants /profile, /settings, and /admin/settings to TUTOR, TEACHER, and STUDENT', () {
      final tutor = PermissionChecker(roles: const ['TUTOR']);
      final teacher = PermissionChecker(roles: const ['TEACHER']);
      final student = PermissionChecker(roles: const ['STUDENT']);

      for (final checker in [tutor, teacher, student]) {
        expect(RouteRegistry.canAccess('/profile', checker), isTrue);
        expect(RouteRegistry.canAccess('/settings', checker), isTrue);
        expect(RouteRegistry.canAccess('/admin/settings', checker), isTrue);
      }
      expect(RouteRegistry.canAccess('/users', teacher), isFalse);
      expect(RouteRegistry.canAccess('/users', student), isFalse);
    });

    testWidgets('Student navigating to Tutor-only /users sees Access Denied', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => AppRouter.buildScreen(
                context: context,
                route: '/users',
                checker: PermissionChecker(roles: const ['STUDENT']),
                onNavigate: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Access Denied'), findsOneWidget);
    });

    for (final role in const ['TUTOR', 'TEACHER', 'STUDENT']) {
      testWidgets(
        '$role accesses Profile & Settings by default from Drawer, Profile, and Dashboard',
        (tester) async {
          tester.view.physicalSize = const Size(560, 960);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          SharedPreferences.setMockInitialValues({});
          final repo = SharedPreferencesThemeRepository(
            await SharedPreferences.getInstance(),
          );

          late WidgetRef appRef;
          await tester.pumpWidget(
            _buildMyAppWithSettings(
              authState: _authStateForRole(role),
              themeRepo: repo,
              onRef: (ref) => appRef = ref,
            ),
          );
          await tester.pumpAndSettle();

          // Drawer includes Profile & Settings by default when omitted by backend.
          await tester.tap(find.byTooltip('Open navigation menu'));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('drawer_default_/profile')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('drawer_default_/settings')),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const ValueKey('drawer_default_/settings')),
          );
          await tester.pumpAndSettle();
          expect(appRef.read(activeRouteProvider), '/settings');
          expect(find.byType(AppearanceSettingsScreen), findsOneWidget);

          // Open Profile via Drawer default item, then open Settings from Profile.
          await tester.tap(find.byTooltip('Open navigation menu'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey('drawer_default_/profile')),
          );
          await tester.pumpAndSettle();
          expect(appRef.read(activeRouteProvider), '/profile');

          await tester.scrollUntilVisible(
            find.text('Appearance & Settings'),
            180,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.tap(find.text('Appearance & Settings'));
          await tester.pumpAndSettle();
          expect(appRef.read(activeRouteProvider), '/settings');
          expect(find.byType(AppearanceSettingsScreen), findsOneWidget);
        },
      );
    }
  });

  group('AppearanceSettingsScreen interactions & global theme updates', () {
    testWidgets(
      'switches Light, Dark, System Sync, all 4 palettes, all 8 fonts, and resets to defaults',
      (tester) async {
        tester.view.physicalSize = const Size(560, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});
        final repo = SharedPreferencesThemeRepository(
          await SharedPreferences.getInstance(),
        );

        late WidgetRef appRef;
        await tester.pumpWidget(
          _buildMyAppWithSettings(
            authState: _authStateForRole('TUTOR'),
            themeRepo: repo,
            onRef: (ref) => appRef = ref,
          ),
        );
        await tester.pumpAndSettle();

        appRef
            .read(activeRouteProvider.notifier)
            .selectRoute('/admin/settings');
        await tester.pumpAndSettle();

        // System Sync follows Android platform brightness dynamically.
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
              .brightness,
          Brightness.dark,
        );
        tester.platformDispatcher.platformBrightnessTestValue =
            Brightness.light;
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
              .brightness,
          Brightness.light,
        );

        // Switch to Dark Mode directly.
        await tester.tap(find.text('Dark Mode'));
        await tester.pumpAndSettle();
        expect(appRef.read(themeControllerProvider).themeMode, ThemeMode.dark);
        expect(
          Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
              .brightness,
          Brightness.dark,
        );
        expect(repo.load().themeMode, ThemeMode.dark);

        // Switch to Light Mode directly.
        await tester.tap(find.text('Light Mode'));
        await tester.pumpAndSettle();
        expect(appRef.read(themeControllerProvider).themeMode, ThemeMode.light);
        expect(
          Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
              .brightness,
          Brightness.light,
        );

        // Switch across all 4 corporate palettes and verify immediate global update.
        final listView = find
            .descendant(
              of: find.byType(AppearanceSettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        for (final palette in CorporateColorPalette.values) {
          await tester.scrollUntilVisible(
            find.text(palette.description),
            180,
            scrollable: listView,
          );
          await tester.tap(find.text(palette.description));
          await tester.pumpAndSettle();
          expect(appRef.read(themeControllerProvider).palette, palette);
          expect(
            Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
                .colorScheme
                .primary,
            palette.primary,
          );
        }

        // Verify all 8 font cards render required metadata and update global TextTheme.
        for (final style in CorporateFontStyle.values) {
          await tester.scrollUntilVisible(
            find.text(style.description),
            200,
            scrollable: listView,
          );
          expect(find.text(style.familyDisplayName), findsOneWidget);
          expect(find.text(style.description), findsOneWidget);
          await tester.tap(find.text(style.description));
          await tester.pumpAndSettle();

          expect(appRef.read(themeControllerProvider).fontStyle, style);
          expect(
            Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
                .textTheme
                .headlineSmall
                ?.fontFamily,
            style.fontFamily,
          );
        }
        expect(find.text('The quick brown fox jumps'), findsWidgets);
        expect(find.text('0123456789'), findsWidgets);
        expect(find.text('Aa'), findsWidgets);

        // Check Live Preview section and readable Fluid Cursive input fallback.
        final cursiveFinder = find.text(
          CorporateFontStyle.fluidCursive.description,
        );
        await tester.scrollUntilVisible(
          cursiveFinder,
          -200,
          scrollable: listView,
        );
        await tester.ensureVisible(cursiveFinder);
        await tester.pumpAndSettle();
        await tester.tap(cursiveFinder);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Academic Performance Overview'),
          240,
          scrollable: listView,
        );
        expect(find.text('PRIMARY ACTION'), findsOneWidget);
        expect(find.text('SECONDARY ACTION'), findsOneWidget);
        final previewField = tester.widget<TextField>(
          find.descendant(
            of: find.byType(AppTextField),
            matching: find.byType(TextField),
          ),
        );
        expect(previewField.style?.fontFamily, 'Inter');

        // Reset to Defaults with confirmation dialog.
        await tester.scrollUntilVisible(
          find.text('Reset to Defaults'),
          -300,
          scrollable: listView,
        );
        await tester.ensureVisible(find.text('Reset to Defaults'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset to Defaults'));
        await tester.pumpAndSettle();
        expect(find.text('Reset Appearance Settings'), findsOneWidget);

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();

        expect(
          appRef.read(themeControllerProvider),
          AppearancePreferences.defaults,
        );
        expect(repo.load(), AppearancePreferences.defaults);
      },
    );

    testWidgets(
      'renders cleanly without overflow on narrow phones and large accessibility text scaling',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = InMemoryThemePreferencesRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              themePreferencesRepositoryProvider.overrideWithValue(repo),
            ],
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 700),
                textScaler: TextScaler.linear(1.6),
              ),
              child: MaterialApp(
                theme: AppTheme.buildTheme(
                  preferences: const AppearancePreferences(
                    themeMode: ThemeMode.light,
                    palette: CorporateColorPalette.emeraldGreen,
                    fontStyle: CorporateFontStyle.obliqueDisplay,
                  ),
                  brightness: Brightness.light,
                ),
                home: const Scaffold(body: AppearanceSettingsScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll through the entire Settings page to ensure zero layout overflows.
        final scrollable = find.byType(Scrollable).first;
        for (var i = 0; i < 8; i++) {
          await tester.drag(scrollable, const Offset(0, -350));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
