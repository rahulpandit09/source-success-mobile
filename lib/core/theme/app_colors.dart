import 'package:material_ui/material_ui.dart';

import 'appearance_preferences.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF2563EB);

  static const Color background = Color(0xFFF5FAFC);

  static const Color gradientStart = Color(0xFFE5F5FC);

  static const Color white = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF101828);

  static const Color textSecondary = Color(0xFF667085);

  static const Color border = Color(0xFFDDE1E6);

  static const Color logoBackground = Color(0xFFC5C9FA);

  static const Color error = Color(0xFFD32F2F);

  static const Color success = Color(0xFF15803D);

  static const Color successBackground = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFB45309);

  static const Color warningBackground = Color(0xFFFEF3C7);

  static const Color infoBackground = Color(0xFFE0F2FE);

  static const Color surfaceMuted = Color(0xFFF2F4F7);
}

@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final CorporateColorPalette palette;
  final Brightness brightness;
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color onPrimary;
  final Color scaffoldBackground;
  final Color surface;
  final Color surfaceMuted;
  final Color gradientStart;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color infoBackground;
  final Color success;
  final Color successBackground;
  final Color warning;
  final Color warningBackground;
  final Color error;
  final Color errorBackground;
  final Color logoBackground;
  final Color cardShadow;

  const AppThemeColors({
    required this.palette,
    required this.brightness,
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.onPrimary,
    required this.scaffoldBackground,
    required this.surface,
    required this.surfaceMuted,
    required this.gradientStart,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.infoBackground,
    required this.success,
    required this.successBackground,
    required this.warning,
    required this.warningBackground,
    required this.error,
    required this.errorBackground,
    required this.logoBackground,
    required this.cardShadow,
  });

  factory AppThemeColors.fromPalette(
    CorporateColorPalette palette,
    Brightness brightness,
  ) {
    if (brightness == Brightness.dark) {
      final primary = palette.lightAccent;
      final onPrimary =
          ThemeData.estimateBrightnessForColor(primary) == Brightness.light
          ? const Color(0xFF09111F)
          : Colors.white;
      return AppThemeColors(
        palette: palette,
        brightness: Brightness.dark,
        primary: primary,
        primaryDark: palette.darkAccent,
        primaryLight: palette.lightAccent,
        onPrimary: onPrimary,
        scaffoldBackground: const Color(0xFF0B1220),
        surface: const Color(0xFF111827),
        surfaceMuted: const Color(0xFF1E293B),
        gradientStart: Color.lerp(
          palette.darkAccent,
          const Color(0xFF0B1220),
          0.52,
        )!,
        border: const Color(0xFF2B3548),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFF94A3B8),
        infoBackground: palette.lightAccent.withValues(alpha: 0.18),
        success: const Color(0xFF4ADE80),
        successBackground: const Color(0xFF052E16),
        warning: const Color(0xFFFBBF24),
        warningBackground: const Color(0xFF451A03),
        error: const Color(0xFFF87171),
        errorBackground: const Color(0xFF450A0A),
        logoBackground: const Color(0xFF1E293B),
        cardShadow: Colors.black.withValues(alpha: 0.28),
      );
    }

    final primary = palette.primary;
    final onPrimary =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF0F172A)
        : Colors.white;
    return AppThemeColors(
      palette: palette,
      brightness: Brightness.light,
      primary: primary,
      primaryDark: palette.darkAccent,
      primaryLight: palette.lightAccent,
      onPrimary: onPrimary,
      scaffoldBackground: const Color(0xFFF5FAFC),
      surface: const Color(0xFFFFFFFF),
      surfaceMuted: const Color(0xFFF2F4F7),
      gradientStart: Color.lerp(palette.lightAccent, Colors.white, 0.80)!,
      border: const Color(0xFFDDE1E6),
      textPrimary: const Color(0xFF101828),
      textSecondary: const Color(0xFF667085),
      infoBackground: palette.primary.withValues(alpha: 0.11),
      success: const Color(0xFF15803D),
      successBackground: const Color(0xFFDCFCE7),
      warning: const Color(0xFFB45309),
      warningBackground: const Color(0xFFFEF3C7),
      error: const Color(0xFFD32F2F),
      errorBackground: const Color(0xFFFEE2E2),
      logoBackground: Color.lerp(palette.lightAccent, Colors.white, 0.72)!,
      cardShadow: Colors.black.withValues(alpha: 0.05),
    );
  }

  @override
  AppThemeColors copyWith({
    CorporateColorPalette? palette,
    Brightness? brightness,
    Color? primary,
    Color? primaryDark,
    Color? primaryLight,
    Color? onPrimary,
    Color? scaffoldBackground,
    Color? surface,
    Color? surfaceMuted,
    Color? gradientStart,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? infoBackground,
    Color? success,
    Color? successBackground,
    Color? warning,
    Color? warningBackground,
    Color? error,
    Color? errorBackground,
    Color? logoBackground,
    Color? cardShadow,
  }) {
    return AppThemeColors(
      palette: palette ?? this.palette,
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      onPrimary: onPrimary ?? this.onPrimary,
      scaffoldBackground: scaffoldBackground ?? this.scaffoldBackground,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      gradientStart: gradientStart ?? this.gradientStart,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      infoBackground: infoBackground ?? this.infoBackground,
      success: success ?? this.success,
      successBackground: successBackground ?? this.successBackground,
      warning: warning ?? this.warning,
      warningBackground: warningBackground ?? this.warningBackground,
      error: error ?? this.error,
      errorBackground: errorBackground ?? this.errorBackground,
      logoBackground: logoBackground ?? this.logoBackground,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      palette: t < 0.5 ? palette : other.palette,
      brightness: t < 0.5 ? brightness : other.brightness,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t) ?? primaryDark,
      primaryLight:
          Color.lerp(primaryLight, other.primaryLight, t) ?? primaryLight,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      scaffoldBackground:
          Color.lerp(scaffoldBackground, other.scaffoldBackground, t) ??
          scaffoldBackground,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceMuted:
          Color.lerp(surfaceMuted, other.surfaceMuted, t) ?? surfaceMuted,
      gradientStart:
          Color.lerp(gradientStart, other.gradientStart, t) ?? gradientStart,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      infoBackground:
          Color.lerp(infoBackground, other.infoBackground, t) ?? infoBackground,
      success: Color.lerp(success, other.success, t) ?? success,
      successBackground:
          Color.lerp(successBackground, other.successBackground, t) ??
          successBackground,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningBackground:
          Color.lerp(warningBackground, other.warningBackground, t) ??
          warningBackground,
      error: Color.lerp(error, other.error, t) ?? error,
      errorBackground:
          Color.lerp(errorBackground, other.errorBackground, t) ??
          errorBackground,
      logoBackground:
          Color.lerp(logoBackground, other.logoBackground, t) ?? logoBackground,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t) ?? cardShadow,
    );
  }
}

extension AppThemeContextExtension on BuildContext {
  AppThemeColors get appColors {
    final theme = Theme.of(this);
    return theme.extension<AppThemeColors>() ??
        AppThemeColors.fromPalette(
          CorporateColorPalette.sapphireBlue,
          theme.brightness,
        );
  }
}
