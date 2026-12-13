import 'package:flutter/material.dart';

/// Inter-based type scale. Few sizes, few weights: hierarchy comes from
/// size and colour, not from bolding everything.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  static TextTheme textTheme(
    Color primary,
    Color secondary, {
    Color? tertiary,
  }) {
    final muted = tertiary ?? secondary;
    TextStyle s(
      double size,
      FontWeight w,
      Color c, {
      double ls = 0,
      double h = 1.4,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

    return TextTheme(
      // Large money figures (POS total, KPIs).
      displaySmall: s(32, FontWeight.w600, primary, ls: -1.0, h: 1.15),
      headlineLarge: s(28, FontWeight.w600, primary, ls: -0.8, h: 1.2),
      // Page titles.
      headlineMedium: s(22, FontWeight.w600, primary, ls: -0.5, h: 1.25),
      headlineSmall: s(20, FontWeight.w600, primary, ls: -0.4, h: 1.3),
      // Section titles.
      titleLarge: s(17, FontWeight.w600, primary, ls: -0.2, h: 1.35),
      titleMedium: s(15, FontWeight.w600, primary, ls: -0.1),
      titleSmall: s(14, FontWeight.w500, primary),
      bodyLarge: s(15, FontWeight.w400, primary, h: 1.5),
      bodyMedium: s(14, FontWeight.w400, secondary, h: 1.45),
      bodySmall: s(13, FontWeight.w400, secondary),
      labelLarge: s(14, FontWeight.w500, primary),
      labelMedium: s(13, FontWeight.w500, secondary),
      labelSmall: s(12, FontWeight.w500, muted, ls: 0.1),
    );
  }

  /// Equal-width digits so prices and quantities align in columns.
  static TextStyle tabular(TextStyle? base) {
    return (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Small uppercase label for table headers and overlines.
  static TextStyle overline(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
    color: color,
  );
}
