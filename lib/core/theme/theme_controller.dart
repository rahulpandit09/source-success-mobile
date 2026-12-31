import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'appearance_preferences.dart';
import 'theme_preferences_repository.dart';

final themePreferencesRepositoryProvider = Provider<ThemePreferencesRepository>(
  (ref) => InMemoryThemePreferencesRepository(),
);

final initialAppearancePreferencesProvider = Provider<AppearancePreferences>(
  (ref) => AppearancePreferences.defaults,
);

class ThemeController extends Notifier<AppearancePreferences> {
  @override
  AppearancePreferences build() {
    return ref.watch(initialAppearancePreferencesProvider);
  }

  ThemePreferencesRepository get _repository =>
      ref.read(themePreferencesRepositoryProvider);

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) return;
    final next = state.copyWith(themeMode: mode);
    state = next;
    await _repository.save(next);
  }

  Future<void> setPalette(CorporateColorPalette palette) async {
    if (state.palette == palette) return;
    final next = state.copyWith(palette: palette);
    state = next;
    await _repository.save(next);
  }

  Future<void> setFontStyle(CorporateFontStyle fontStyle) async {
    if (state.fontStyle == fontStyle) return;
    final next = state.copyWith(fontStyle: fontStyle);
    state = next;
    await _repository.save(next);
  }

  Future<void> resetToDefaults() async {
    state = AppearancePreferences.defaults;
    await _repository.reset();
    await _repository.save(AppearancePreferences.defaults);
  }
}

final themeControllerProvider =
    NotifierProvider<ThemeController, AppearancePreferences>(
      ThemeController.new,
    );
