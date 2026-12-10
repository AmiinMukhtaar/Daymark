import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Daymark ships with two themes only.
enum AppThemeVariant { light, dark }

extension AppThemeVariantInfo on AppThemeVariant {
  String get label => switch (this) {
    AppThemeVariant.light => 'Light',
    AppThemeVariant.dark => 'Dark',
  };

  String get description => switch (this) {
    AppThemeVariant.light => 'Bright and clean',
    AppThemeVariant.dark => 'Soft charcoal',
  };

  bool get isDark => this == AppThemeVariant.dark;
}

abstract final class LightColors {
  static const Color background = Color(0xFFF1F1F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFE8E8EB);
  static const Color textPrimary = Color(0xFF0D0D0D);
  static const Color textSecondary = Color(0xFF4A4A4A);
  static const Color border = Color(0xFFD8D8DC);

  static const Color glassTextPrimary = Color(0xFF1B1B21);
  static const Color glassTextSecondary = Color(0xFF6C6C78);
  static const Color glassShadow = Color(0xFF3A3A6A);

  static const Color backdropTop = Color(0xFFF6F7FB);
  static const Color backdropMid = Color(0xFFEDEEF8);
  static const Color backdropBottom = Color(0xFFF8F1F6);

  static const Color glowA = Color(0xFF000000);
  static const Color glowB = Color(0xFF212121);
  static const Color glowC = Color(0xFF000000);
}

abstract final class DarkColors {
  static const Color background = Color(0xFF18191B);
  static const Color surface = Color(0xFF232427);
  static const Color surfaceSecondary = Color(0xFF2B2D31);
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFFB5B7BC);
  static const Color border = Color(0xFF3A3C42);

  static const Color backdropTop = Color(0xFF17181A);
  static const Color backdropMid = Color(0xFF202124);
  static const Color backdropBottom = Color(0xFF16171A);

  static const Color glowA = Color(0xFF9A9AA6);
  static const Color glowB = Color(0xFF7A7A86);
  static const Color glowC = Color(0xFFB4B4BC);
}

class AppTheme {
  const AppTheme._();

  static ThemeData themeFor(AppThemeVariant variant) =>
      _build(AppPalette.forVariant(variant));

  static ThemeData get lightTheme => themeFor(AppThemeVariant.light);
  static ThemeData get darkTheme => themeFor(AppThemeVariant.dark);

  /// The palette of whichever theme is active.
  static AppPalette paletteOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppPalette.dark
            : AppPalette.light);
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color backgroundOf(BuildContext context) =>
      paletteOf(context).background;

  static Color surfaceOf(BuildContext context) => paletteOf(context).surface;

  static Color surfaceSecondaryOf(BuildContext context) =>
      paletteOf(context).surfaceSecondary;

  static Color borderOf(BuildContext context) => paletteOf(context).border;

  static ThemeData _build(AppPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final base = ThemeData(brightness: brightness, useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      extensions: <ThemeExtension<dynamic>>[p],
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.flatTextPrimary,
        onPrimary: p.onInk,
        secondary: p.flatTextSecondary,
        onSecondary: p.onInk,
        error: p.danger,
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.flatTextPrimary,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        base.textTheme,
      ).apply(bodyColor: p.flatTextPrimary, displayColor: p.flatTextPrimary),
      iconTheme: IconThemeData(color: p.flatTextPrimary),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surface,
        dialBackgroundColor: p.surfaceSecondary,
        hourMinuteColor: p.surfaceSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
    );
  }
}

/// Every colour the design needs, attached to ThemeData so any widget can
/// read it with `AppTheme.paletteOf(context)`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.variant,
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.border,
    required this.flatTextPrimary,
    required this.flatTextSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.onInk,
    required this.chipFill,
    required this.chipBorder,
    required this.hairline,
    required this.glassBorder,
    required this.shadow,
    required this.glassTopAlpha,
    required this.glassBottomAlpha,
    required this.backgroundGradient,
    required this.glowA,
    required this.glowB,
    required this.glowC,
    required this.glowOpacityA,
    required this.glowOpacityB,
    required this.glowOpacityC,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final AppThemeVariant variant;
  final bool isDark;

  // Flat surfaces (sheets, pickers).
  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color border;
  final Color flatTextPrimary;
  final Color flatTextSecondary;

  // Glass screens.
  final Color textPrimary;
  final Color textSecondary;

  /// Text / icon colour that sits on a [textPrimary] filled shape.
  final Color onInk;
  final Color chipFill;
  final Color chipBorder;
  final Color hairline;
  final Color glassBorder;
  final Color shadow;
  final double glassTopAlpha;
  final double glassBottomAlpha;

  // Page backdrop.
  final List<Color> backgroundGradient;
  final Color glowA;
  final Color glowB;
  final Color glowC;
  final double glowOpacityA;
  final double glowOpacityB;
  final double glowOpacityC;

  // Status colours.
  final Color success;
  final Color warning;
  final Color danger;

  static AppPalette forVariant(AppThemeVariant v) => switch (v) {
    AppThemeVariant.light => light,
    AppThemeVariant.dark => dark,
  };

  static final AppPalette light = AppPalette(
    variant: AppThemeVariant.light,
    isDark: false,
    background: LightColors.background,
    surface: LightColors.surface,
    surfaceSecondary: LightColors.surfaceSecondary,
    border: LightColors.border,
    flatTextPrimary: LightColors.textPrimary,
    flatTextSecondary: LightColors.textSecondary,
    textPrimary: LightColors.glassTextPrimary,
    textSecondary: LightColors.glassTextSecondary,
    onInk: Colors.white,
    chipFill: Colors.black.withValues(alpha: 0.045),
    chipBorder: Colors.black.withValues(alpha: 0.06),
    hairline: Colors.black.withValues(alpha: 0.06),
    glassBorder: Colors.white.withValues(alpha: 0.9),
    shadow: LightColors.glassShadow.withValues(alpha: 0.08),
    glassTopAlpha: 0.80,
    glassBottomAlpha: 0.48,
    backgroundGradient: const [
      LightColors.backdropTop,
      LightColors.backdropMid,
      LightColors.backdropBottom,
    ],
    glowA: LightColors.glowA,
    glowB: LightColors.glowB,
    glowC: LightColors.glowC,
    glowOpacityA: 0.22,
    glowOpacityB: 0.187,
    glowOpacityC: 0.132,
    success: const Color(0xFF2F9E6E),
    warning: const Color(0xFFE2A336),
    danger: const Color(0xFFE5484D),
  );

  static final AppPalette dark = AppPalette(
    variant: AppThemeVariant.dark,
    isDark: true,
    background: DarkColors.background,
    surface: DarkColors.surface,
    surfaceSecondary: DarkColors.surfaceSecondary,
    border: DarkColors.border,
    flatTextPrimary: DarkColors.textPrimary,
    flatTextSecondary: DarkColors.textSecondary,
    textPrimary: DarkColors.textPrimary,
    textSecondary: DarkColors.textSecondary,
    onInk: DarkColors.background,
    chipFill: Colors.white.withValues(alpha: 0.07),
    chipBorder: Colors.white.withValues(alpha: 0.11),
    hairline: Colors.white.withValues(alpha: 0.09),
    glassBorder: Colors.white.withValues(alpha: 0.18),
    shadow: Colors.black.withValues(alpha: 0.40),
    glassTopAlpha: 0.09,
    glassBottomAlpha: 0.04,
    backgroundGradient: const [
      DarkColors.backdropTop,
      DarkColors.backdropMid,
      DarkColors.backdropBottom,
    ],
    glowA: DarkColors.glowA,
    glowB: DarkColors.glowB,
    glowC: DarkColors.glowC,
    glowOpacityA: 0.15,
    glowOpacityB: 0.11,
    glowOpacityC: 0.08,
    success: const Color(0xFF4FD196),
    warning: const Color(0xFFF2B44D),
    danger: const Color(0xFFFF6B6B),
  );

  // Palettes are looked up by variant and never modified, so copyWith has
  // nothing to copy and lerp switches at the halfway point.
  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}
