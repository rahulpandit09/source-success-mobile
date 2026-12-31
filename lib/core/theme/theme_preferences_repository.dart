import 'package:shared_preferences/shared_preferences.dart';

import 'appearance_preferences.dart';

class AppearanceStorageKeys {
  AppearanceStorageKeys._();

  static const String themeMode = 'vidyasetu_appearance_theme_mode';
  static const String palette = 'vidyasetu_appearance_palette';
  static const String fontStyle = 'vidyasetu_appearance_font_style';
}

abstract class ThemePreferencesRepository {
  AppearancePreferences load();

  Future<void> save(AppearancePreferences preferences);

  Future<void> reset();
}

class SharedPreferencesThemeRepository implements ThemePreferencesRepository {
  final SharedPreferences _prefs;

  SharedPreferencesThemeRepository(this._prefs);

  @override
  AppearancePreferences load() {
    try {
      final rawMode = _prefs.getString(AppearanceStorageKeys.themeMode);
      final rawPalette = _prefs.getString(AppearanceStorageKeys.palette);
      final rawFont = _prefs.getString(AppearanceStorageKeys.fontStyle);

      return AppearancePreferences(
        themeMode: AppearancePreferences.themeModeFromKey(rawMode),
        palette: CorporateColorPalette.fromStorageKey(rawPalette),
        fontStyle: CorporateFontStyle.fromStorageKey(rawFont),
      );
    } catch (_) {
      return AppearancePreferences.defaults;
    }
  }

  @override
  Future<void> save(AppearancePreferences preferences) async {
    await _prefs.setString(
      AppearanceStorageKeys.themeMode,
      AppearancePreferences.themeModeToKey(preferences.themeMode),
    );
    await _prefs.setString(
      AppearanceStorageKeys.palette,
      preferences.palette.storageKey,
    );
    await _prefs.setString(
      AppearanceStorageKeys.fontStyle,
      preferences.fontStyle.storageKey,
    );
  }

  @override
  Future<void> reset() async {
    await _prefs.remove(AppearanceStorageKeys.themeMode);
    await _prefs.remove(AppearanceStorageKeys.palette);
    await _prefs.remove(AppearanceStorageKeys.fontStyle);
  }
}

class InMemoryThemePreferencesRepository implements ThemePreferencesRepository {
  AppearancePreferences _stored;

  InMemoryThemePreferencesRepository([
    AppearancePreferences initial = AppearancePreferences.defaults,
  ]) : _stored = initial;

  @override
  AppearancePreferences load() => _stored;

  @override
  Future<void> save(AppearancePreferences preferences) async {
    _stored = preferences;
  }

  @override
  Future<void> reset() async {
    _stored = AppearancePreferences.defaults;
  }
}
