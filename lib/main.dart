import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/theme_preferences_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPreferences = await SharedPreferences.getInstance();
  final themeRepository = SharedPreferencesThemeRepository(sharedPreferences);
  final initialPreferences = themeRepository.load();

  runApp(
    ProviderScope(
      overrides: [
        themePreferencesRepositoryProvider.overrideWithValue(themeRepository),
        initialAppearancePreferencesProvider.overrideWithValue(
          initialPreferences,
        ),
      ],
      child: const MyApp(),
    ),
  );
}
