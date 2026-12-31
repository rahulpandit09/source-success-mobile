import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'appearance_preferences.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => buildTheme(
    preferences: AppearancePreferences.defaults,
    brightness: Brightness.light,
  );

  static ThemeData get darkTheme => buildTheme(
    preferences: AppearancePreferences.defaults,
    brightness: Brightness.dark,
  );

  static TextStyle inputTextStyle(
    BuildContext context, {
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final bodyMedium = theme.textTheme.bodyMedium;
    final usesFallback =
        bodyMedium?.fontFamily == CorporateFontStyle.fluidCursive.fontFamily;
    return TextStyle(
      fontFamily: usesFallback
          ? CorporateFontStyle.sansSerifNormal.fontFamily
          : bodyMedium?.fontFamily,
      fontStyle: usesFallback ? FontStyle.normal : bodyMedium?.fontStyle,
      fontFamilyFallback: const ['Inter'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? colors.textPrimary,
    );
  }

  static TextTheme buildTextTheme({
    required CorporateFontStyle fontStyle,
    required AppThemeColors colors,
  }) {
    final base = fontStyle.defaultFontStyle;
    final family = fontStyle.fontFamily;
    final readableFamily = fontStyle.usesReadableInputFallback
        ? CorporateFontStyle.sansSerifNormal.fontFamily
        : family;
    final readableStyle = fontStyle.usesReadableInputFallback
        ? FontStyle.normal
        : base;

    TextStyle style({
      required double size,
      required FontWeight weight,
      double? height,
      Color? color,
      bool readableFallback = false,
    }) {
      return TextStyle(
        fontFamily: readableFallback ? readableFamily : family,
        fontStyle: readableFallback ? readableStyle : base,
        fontFamilyFallback: const ['Inter'],
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color ?? colors.textPrimary,
      );
    }

    return TextTheme(
      displaySmall: style(size: 30, weight: FontWeight.w800, height: 1.2),
      headlineMedium: style(size: 24, weight: FontWeight.w800, height: 1.25),
      headlineSmall: style(size: 20, weight: FontWeight.w800, height: 1.28),
      titleLarge: style(size: 18, weight: FontWeight.w700, height: 1.3),
      titleMedium: style(size: 16, weight: FontWeight.w700, height: 1.35),
      titleSmall: style(
        size: 14,
        weight: FontWeight.w600,
        height: 1.35,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
      bodyLarge: style(
        size: 16,
        weight: FontWeight.w500,
        height: 1.45,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
      bodyMedium: style(size: 14, weight: FontWeight.w400, height: 1.45),
      bodySmall: style(
        size: 12,
        weight: FontWeight.w400,
        height: 1.4,
        color: colors.textSecondary,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
      labelLarge: style(
        size: 14,
        weight: FontWeight.w700,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
      labelMedium: style(
        size: 12,
        weight: FontWeight.w600,
        color: colors.textSecondary,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
      labelSmall: style(
        size: 11,
        weight: FontWeight.w600,
        color: colors.textSecondary,
        readableFallback: fontStyle.usesReadableInputFallback,
      ),
    );
  }

  static ThemeData buildTheme({
    required AppearancePreferences preferences,
    required Brightness brightness,
  }) {
    final colors = AppThemeColors.fromPalette(preferences.palette, brightness);
    final isDark = brightness == Brightness.dark;
    final textTheme = buildTextTheme(
      fontStyle: preferences.fontStyle,
      colors: colors,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.infoBackground,
      onPrimaryContainer: colors.primary,
      secondary: isDark ? colors.palette.primary : colors.primaryDark,
      onSecondary: Colors.white,
      secondaryContainer: colors.surfaceMuted,
      onSecondaryContainer: colors.textPrimary,
      tertiary: colors.primaryLight,
      onTertiary: isDark ? const Color(0xFF09111F) : Colors.white,
      error: colors.error,
      onError: isDark ? const Color(0xFF280505) : Colors.white,
      errorContainer: colors.errorBackground,
      onErrorContainer: colors.error,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceMuted,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.border,
      outlineVariant: colors.border.withValues(alpha: 0.6),
      shadow: colors.cardShadow,
    );

    final defaultInputStyle = TextStyle(
      fontFamily: preferences.fontStyle.usesReadableInputFallback
          ? CorporateFontStyle.sansSerifNormal.fontFamily
          : preferences.fontStyle.fontFamily,
      fontStyle: preferences.fontStyle.usesReadableInputFallback
          ? FontStyle.normal
          : preferences.fontStyle.defaultFontStyle,
      fontFamilyFallback: const ['Inter'],
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.scaffoldBackground,
      fontFamily: preferences.fontStyle.fontFamily,
      fontFamilyFallback: const ['Inter'],
      textTheme: textTheme,
      extensions: [colors],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: colors.textPrimary,
        ),
        iconTheme: IconThemeData(color: colors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.border),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.infoBackground,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? colors.primary : colors.textSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colors.primary : colors.textSecondary,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.primary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? colors.primary : null;
        }),
        checkColor: WidgetStatePropertyAll(colors.onPrimary),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? colors.onPrimary
              : null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? colors.primary : null;
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceMuted,
        selectedColor: colors.infoBackground,
        labelStyle: textTheme.labelMedium?.copyWith(color: colors.textPrimary),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.primary,
        unselectedLabelColor: colors.textSecondary,
        indicatorColor: colors.primary,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colors.textPrimary,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1E293B)
            : const Color(0xFF101828),
        contentTextStyle: defaultInputStyle.copyWith(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        hintStyle: defaultInputStyle.copyWith(
          color: colors.textSecondary,
          fontSize: 15,
        ),
        labelStyle: defaultInputStyle.copyWith(
          color: colors.textSecondary,
          fontSize: 15,
        ),
        errorStyle: defaultInputStyle.copyWith(
          color: colors.error,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
    );
  }
}
