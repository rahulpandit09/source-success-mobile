import 'package:material_ui/material_ui.dart';

enum CorporateColorPalette {
  sapphireBlue(
    storageKey: 'sapphire_blue',
    label: 'Sapphire Blue',
    description: 'Default corporate blue',
    primary: Color(0xFF2563EB),
    darkAccent: Color(0xFF1E40AF),
    lightAccent: Color(0xFF60A5FA),
    isDefault: true,
  ),
  emeraldGreen(
    storageKey: 'emerald_green',
    label: 'Emerald Green',
    description: 'Balanced academic green',
    primary: Color(0xFF059669),
    darkAccent: Color(0xFF065F46),
    lightAccent: Color(0xFF34D399),
  ),
  copperMineral(
    storageKey: 'copper_mineral',
    label: 'Copper Mineral',
    description: 'Warm bronze & terracotta',
    primary: Color(0xFFB45309),
    darkAccent: Color(0xFF92400E),
    lightAccent: Color(0xFFD97745),
  ),
  amethystPurple(
    storageKey: 'amethyst_purple',
    label: 'Amethyst Purple',
    description: 'Vibrant royal violet',
    primary: Color(0xFF7C3AED),
    darkAccent: Color(0xFF581C87),
    lightAccent: Color(0xFFA78BFA),
  );

  final String storageKey;
  final String label;
  final String description;
  final Color primary;
  final Color darkAccent;
  final Color lightAccent;
  final bool isDefault;

  const CorporateColorPalette({
    required this.storageKey,
    required this.label,
    required this.description,
    required this.primary,
    required this.darkAccent,
    required this.lightAccent,
    this.isDefault = false,
  });

  static CorporateColorPalette fromStorageKey(String? key) {
    final normalized = key?.trim().toLowerCase();
    for (final value in values) {
      if (value.storageKey == normalized) {
        return value;
      }
    }
    return CorporateColorPalette.sapphireBlue;
  }
}

enum CorporateFontStyle {
  sansSerifNormal(
    storageKey: 'sans_serif_normal',
    label: 'Sans-Serif Normal',
    familyDisplayName: 'Inter',
    description: 'Clean geometric clarity for everyday reading',
    fontFamily: 'Inter',
    defaultFontStyle: FontStyle.normal,
  ),
  slantedItalic(
    storageKey: 'slanted_italic',
    label: 'Slanted Italic',
    familyDisplayName: 'Inter Italic',
    description: 'Dynamic editorial slant with crisp legibility',
    fontFamily: 'InterItalic',
    defaultFontStyle: FontStyle.italic,
  ),
  technicalMonospace(
    storageKey: 'technical_monospace',
    label: 'Technical Monospace',
    familyDisplayName: 'JetBrains Mono',
    description: 'Fixed-width precision for numbers and data',
    fontFamily: 'JetBrainsMono',
    defaultFontStyle: FontStyle.normal,
  ),
  classicSerif(
    storageKey: 'classic_serif',
    label: 'Classic Serif',
    familyDisplayName: 'Playfair Display',
    description: 'Editorial elegance for academic distinction',
    fontFamily: 'PlayfairDisplay',
    defaultFontStyle: FontStyle.normal,
  ),
  fluidCursive(
    storageKey: 'fluid_cursive',
    label: 'Fluid Cursive',
    familyDisplayName: 'Dancing Script',
    description: 'Expressive script with readable form fallback',
    fontFamily: 'DancingScript',
    defaultFontStyle: FontStyle.normal,
    usesReadableInputFallback: true,
  ),
  softRounded(
    storageKey: 'soft_rounded',
    label: 'Soft Rounded',
    familyDisplayName: 'Nunito',
    description: 'Friendly rounded letterforms for warm UX',
    fontFamily: 'Nunito',
    defaultFontStyle: FontStyle.normal,
  ),
  compactCondensed(
    storageKey: 'compact_condensed',
    label: 'Compact Condensed',
    familyDisplayName: 'Roboto Condensed',
    description: 'Space-efficient typography for dense screens',
    fontFamily: 'RobotoCondensed',
    defaultFontStyle: FontStyle.normal,
  ),
  obliqueDisplay(
    storageKey: 'oblique_display',
    label: 'Oblique Display',
    familyDisplayName: 'Montserrat Bold Italic',
    description: 'Bold angled presence for confident headers',
    fontFamily: 'MontserratBoldItalic',
    defaultFontStyle: FontStyle.italic,
    baseWeightDelta: 1,
  );

  final String storageKey;
  final String label;
  final String familyDisplayName;
  final String description;
  final String fontFamily;
  final FontStyle defaultFontStyle;
  final bool usesReadableInputFallback;
  final int baseWeightDelta;

  const CorporateFontStyle({
    required this.storageKey,
    required this.label,
    required this.familyDisplayName,
    required this.description,
    required this.fontFamily,
    required this.defaultFontStyle,
    this.usesReadableInputFallback = false,
    this.baseWeightDelta = 0,
  });

  static CorporateFontStyle fromStorageKey(String? key) {
    final normalized = key?.trim().toLowerCase();
    for (final value in values) {
      if (value.storageKey == normalized) {
        return value;
      }
    }
    return CorporateFontStyle.sansSerifNormal;
  }
}

class AppearancePreferences {
  final ThemeMode themeMode;
  final CorporateColorPalette palette;
  final CorporateFontStyle fontStyle;

  const AppearancePreferences({
    required this.themeMode,
    required this.palette,
    required this.fontStyle,
  });

  static const AppearancePreferences defaults = AppearancePreferences(
    themeMode: ThemeMode.system,
    palette: CorporateColorPalette.sapphireBlue,
    fontStyle: CorporateFontStyle.sansSerifNormal,
  );

  bool get isDefault => this == defaults;

  AppearancePreferences copyWith({
    ThemeMode? themeMode,
    CorporateColorPalette? palette,
    CorporateFontStyle? fontStyle,
  }) {
    return AppearancePreferences(
      themeMode: themeMode ?? this.themeMode,
      palette: palette ?? this.palette,
      fontStyle: fontStyle ?? this.fontStyle,
    );
  }

  static String themeModeToKey(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }

  static ThemeMode themeModeFromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.system,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppearancePreferences &&
        other.themeMode == themeMode &&
        other.palette == palette &&
        other.fontStyle == fontStyle;
  }

  @override
  int get hashCode => Object.hash(themeMode, palette, fontStyle);
}
