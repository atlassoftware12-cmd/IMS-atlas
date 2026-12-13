import 'package:flutter/material.dart';

/// AtlasIMS colour tokens.
///
/// The palette is deliberately quiet: warm neutrals carry the interface,
/// near-black "ink" marks primary actions, and a single deep green is
/// reserved for money coming in and positive outcomes. Status colours are
/// used as small accents (dots, text), never as large fills.
abstract final class AppColors {
  // Ink & accent
  static const Color ink = Color(0xFF17181A);
  static const Color accent = Color(0xFF0F7A5A);
  static const Color accentDark = Color(0xFF3BC48F);

  // Legacy aliases kept so existing call sites compile.
  static const Color primary = ink;
  static const Color primaryLight = Color(0xFF3A3C40);
  static const Color primaryDark = Color(0xFFF2F2F0);
  static const Color secondary = accent;
  static const Color secondaryDark = accentDark;

  // Status
  static const Color success = accent;
  static const Color warning = Color(0xFFB4690E);
  static const Color danger = Color(0xFFC8372D);
  static const Color info = Color(0xFF2F6FDB);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF7F7F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSubtle = Color(0xFFF1F1EE);
  static const Color lightBorder = Color(0xFFE6E6E2);
  static const Color lightBorderStrong = Color(0xFFD5D5D0);
  static const Color lightTextPrimary = Color(0xFF17181A);
  static const Color lightTextSecondary = Color(0xFF5E6166);
  static const Color lightTextTertiary = Color(0xFF8D9096);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0E0F10);
  static const Color darkSurface = Color(0xFF161719);
  static const Color darkSubtle = Color(0xFF1D1F21);
  static const Color darkBorder = Color(0xFF27292C);
  static const Color darkBorderStrong = Color(0xFF34373B);
  static const Color darkTextPrimary = Color(0xFFEDEDEB);
  static const Color darkTextSecondary = Color(0xFFA2A4A8);
  static const Color darkTextTertiary = Color(0xFF6F7277);
}

/// Mode-aware semantic tokens not covered by [ColorScheme].
/// Read with `context.palette` (see [PaletteContext]).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.subtle,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.positive,
    required this.warning,
    required this.danger,
  });

  final Color background;
  final Color subtle;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color positive;
  final Color warning;
  final Color danger;

  static const light = AppPalette(
    background: AppColors.lightBackground,
    subtle: AppColors.lightSubtle,
    border: AppColors.lightBorder,
    borderStrong: AppColors.lightBorderStrong,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    positive: AppColors.accent,
    warning: AppColors.warning,
    danger: AppColors.danger,
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    subtle: AppColors.darkSubtle,
    border: AppColors.darkBorder,
    borderStrong: AppColors.darkBorderStrong,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    positive: AppColors.accentDark,
    warning: Color(0xFFE0A04A),
    danger: Color(0xFFF07167),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, other.background),
      subtle: l(subtle, other.subtle),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      positive: l(positive, other.positive),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
