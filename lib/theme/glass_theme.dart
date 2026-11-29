import 'package:flutter/material.dart';

/// Central design tokens for the Liquid Glass look.
///
/// Everything visual in Lumina is derived from these values so the whole app
/// stays consistent: one palette, one blur radius, one set of corner radii.
class GlassTheme {
  GlassTheme._();

  // ---------------------------------------------------------------------------
  // Palette
  // ---------------------------------------------------------------------------
  static const Color ink = Color(0xFF05060A);
  static const Color inkSoft = Color(0xFF0B0E16);

  static const Color accent = Color(0xFF7C5CFF); // violet
  static const Color accentAlt = Color(0xFF22D3EE); // cyan
  static const Color accentWarm = Color(0xFFFF6B9A); // pink

  static const Color textPrimary = Color(0xFFF6F7FB);
  static const Color textSecondary = Color(0xB3F6F7FB); // 70%
  static const Color textTertiary = Color(0x80F6F7FB); // 50%

  // ---------------------------------------------------------------------------
  // Glass surfaces
  // ---------------------------------------------------------------------------
  /// Fill for a raised glass card.
  static const List<Color> glassFill = <Color>[
    Color(0x26FFFFFF), // 15%
    Color(0x0DFFFFFF), // 5%
  ];

  /// Fill for a pressed / recessed glass surface.
  static const List<Color> glassFillDim = <Color>[
    Color(0x14FFFFFF),
    Color(0x08FFFFFF),
  ];

  /// Hairline border that catches the light on the top-left edge.
  static const List<Color> glassBorder = <Color>[
    Color(0x59FFFFFF), // 35%
    Color(0x0FFFFFFF), // 6%
  ];

  /// Specular sheen painted over the top of a glass panel.
  static const List<Color> sheen = <Color>[
    Color(0x1FFFFFFF),
    Color(0x00FFFFFF),
  ];

  static const double blur = 28;
  static const double blurHeavy = 44;

  static const double radiusSm = 16;
  static const double radiusMd = 22;
  static const double radiusLg = 30;
  static const double radiusXl = 38;

  // ---------------------------------------------------------------------------
  // Motion
  // ---------------------------------------------------------------------------
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 620);

  static const Curve easeOut = Cubic(0.16, 1, 0.3, 1);
  static const Curve easeInOut = Cubic(0.65, 0, 0.35, 1);

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[accent, accentAlt],
  );

  static const LinearGradient warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[accentWarm, accent],
  );

  static const LinearGradient borderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: glassBorder,
  );

  static const LinearGradient sheenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: sheen,
  );

  // ---------------------------------------------------------------------------
  // Shadows
  // ---------------------------------------------------------------------------
  static List<BoxShadow> get softShadow => const <BoxShadow>[
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 32,
          offset: Offset(0, 16),
        ),
      ];

  static List<BoxShadow> glow(Color color, {double opacity = 0.45}) =>
      <BoxShadow>[
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 42,
          spreadRadius: -6,
          offset: const Offset(0, 12),
        ),
      ];

  // ---------------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------------
  static const String fontFamily = 'Roboto';

  static TextTheme textTheme() {
    return const TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        color: textPrimary,
        height: 1.1,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textSecondary,
        height: 1.4,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: textTertiary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: textTertiary,
      ),
    );
  }

  static ThemeData themeData() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(
      surface: ink,
      primary: accent,
      secondary: accentAlt,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: ink,
      fontFamily: fontFamily,
      textTheme: textTheme(),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// Compatibility shim.
///
/// `Color.withValues` only exists from Flutter 3.27; this project targets the
/// 3.24 stable channel, so the same call site is provided here via an
/// extension. On newer SDKs the built-in method wins and this is simply
/// unused.
extension ColorValuesCompat on Color {
  Color withValues({
    double? alpha,
    double? red,
    double? green,
    double? blue,
  }) {
    if (alpha != null) return withOpacity(alpha);
    return this;
  }
}
