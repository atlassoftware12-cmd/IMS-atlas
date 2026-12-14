import 'package:flutter/material.dart';

/// Two typefaces, each with one job:
/// - JetBrains Mono (the ATLAS Software Nepal website face) for headings,
///   figures and labels: prices, totals and stock line up in columns.
/// - Inter for anything people read in sentences.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';
  static const String monoFamily = 'JetBrainsMono';

  static TextTheme textTheme(
    Color primary,
    Color secondary, {
    Color? tertiary,
    Color? heading,
  }) {
    final muted = tertiary ?? secondary;
    final head = heading ?? primary;
    TextStyle s(
      double size,
      FontWeight w,
      Color c, {
      double ls = 0,
      double h = 1.4,
      String family = fontFamily,
    }) => TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

    return TextTheme(
      // Large money figures (POS total, KPIs).
      displaySmall: s(
        30,
        FontWeight.w600,
        head,
        ls: -1.2,
        h: 1.1,
        family: monoFamily,
      ),
      headlineLarge: s(
        26,
        FontWeight.w600,
        head,
        ls: -1.0,
        h: 1.15,
        family: monoFamily,
      ),
      // Page titles.
      headlineMedium: s(
        21,
        FontWeight.w600,
        head,
        ls: -0.6,
        h: 1.2,
        family: monoFamily,
      ),
      headlineSmall: s(
        18,
        FontWeight.w600,
        head,
        ls: -0.4,
        h: 1.25,
        family: monoFamily,
      ),
      // Section titles.
      titleLarge: s(
        16,
        FontWeight.w600,
        head,
        ls: -0.3,
        h: 1.3,
        family: monoFamily,
      ),
      titleMedium: s(14.5, FontWeight.w600, primary, ls: -0.1),
      titleSmall: s(14, FontWeight.w500, primary),
      bodyLarge: s(15, FontWeight.w400, primary, h: 1.5),
      bodyMedium: s(14, FontWeight.w400, secondary, h: 1.45),
      bodySmall: s(13, FontWeight.w400, secondary),
      labelLarge: s(14, FontWeight.w600, primary),
      labelMedium: s(13, FontWeight.w500, secondary),
      labelSmall: s(11, FontWeight.w500, muted, ls: 0.6, family: monoFamily),
    );
  }

  /// Figures: monospaced, so prices and quantities align in columns.
  static TextStyle tabular(TextStyle? base) {
    return (base ?? const TextStyle()).copyWith(
      fontFamily: monoFamily,
      letterSpacing: -0.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Small uppercase label for table headers, overlines and tags.
  static TextStyle overline(Color color) => TextStyle(
    fontFamily: monoFamily,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.0,
    color: color,
  );
}
