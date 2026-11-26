import 'package:flutter/material.dart';

/// "Midnight Pulse" palette.
class PulseColors {
  PulseColors._();

  static const bg = Color(0xFF090B14);
  static const surface = Color(0xFF171A29);
  static const surfaceHigh = Color(0xFF21253A);
  static const primary = Color(0xFFA78BFA);
  static const secondary = Color(0xFFFF7A90);
  static const text = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFA1A1B5);
  static const divider = Color(0xFF262A3D);

  /// Per-track accent derived from the track id (stable hue per song).
  static Color accentFor(int id) {
    final hue = (id.abs() % 360).toDouble();
    return HSLColor.fromAHSL(1, hue, 0.55, 0.42).toColor();
  }
}

/// Opacity helper that works on every Flutter version.
Color tint(Color c, double opacity) =>
    c.withAlpha((opacity.clamp(0.0, 1.0) * 255).round());

/// 8 dp spacing grid.
class Space {
  Space._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
}

class Radii {
  Radii._();
  static const double s = 12;
  static const double m = 16;
  static const double l = 24;
}

/// Four-level type scale: 28 / 20 / 15 / 12.
class PulseText {
  PulseText._();

  static const display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.5,
    color: PulseColors.text,
  );
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: PulseColors.text,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: PulseColors.text,
  );
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: PulseColors.textSecondary,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: PulseColors.primary,
      onPrimary: PulseColors.bg,
      secondary: PulseColors.secondary,
      onSecondary: PulseColors.bg,
      surface: PulseColors.surface,
      onSurface: PulseColors.text,
      error: PulseColors.secondary,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: PulseColors.bg,
      dividerColor: PulseColors.divider,
      textTheme: const TextTheme(
        headlineMedium: PulseText.display,
        titleLarge: PulseText.title,
        bodyLarge: PulseText.body,
        bodyMedium: PulseText.body,
        bodySmall: PulseText.caption,
        labelSmall: PulseText.caption,
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: PulseColors.primary),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PulseColors.surfaceHigh,
        contentTextStyle: PulseText.body,
      ),
    );
  }
}
