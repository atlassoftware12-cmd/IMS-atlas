import 'package:flutter/material.dart';

/// AtlasIMS colour tokens.
///
/// A confident indigo-violet brand carries primary actions, navigation and
/// focus. Emerald is kept for money coming in (Charge, positive totals).
/// Amber and rose signal low and out-of-stock. Categories, avatars and charts
/// draw from [AppColors.swatches] so the interface stays colourful but
/// consistent.
abstract final class AppColors {
  // Brand
  static const Color brand = Color(0xFF5B4BEB);
  static const Color brandDeep = Color(0xFF4335D1);
  static const Color brandViolet = Color(0xFF8B5CF6);
  static const Color brandOnDark = Color(0xFF9D92FF);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFFA855F7)],
  );

  static const LinearGradient moneyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF059669), Color(0xFF10B981)],
  );

  // Money / positive
  static const Color accent = Color(0xFF059669);
  static const Color accentDark = Color(0xFF34D399);

  // Legacy aliases kept so existing call sites compile.
  static const Color ink = Color(0xFF0F172A);
  static const Color primary = brand;
  static const Color primaryLight = brandViolet;
  static const Color primaryDark = brandOnDark;
  static const Color secondary = accent;
  static const Color secondaryDark = accentDark;

  // Status
  static const Color success = accent;
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFE11D48);
  static const Color info = Color(0xFF0EA5E9);

  /// Categorical colours for avatars, categories and chart series.
  static const List<Color> swatches = [
    Color(0xFF6366F1), // indigo
    Color(0xFF0EA5E9), // sky
    Color(0xFF10B981), // emerald
    Color(0xFFF59E0B), // amber
    Color(0xFFF43F5E), // rose
    Color(0xFF8B5CF6), // violet
    Color(0xFF14B8A6), // teal
    Color(0xFFF97316), // orange
  ];

  /// Stable colour for any label (category name, customer, product).
  static Color swatchFor(String? key) {
    if (key == null || key.isEmpty) return swatches.first;
    var h = 0;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return swatches[h % swatches.length];
  }

  // Sidebar (same in both modes: a deep navy rail frames the app)
  static const Color sidebar = Color(0xFF0F1225);
  static const Color sidebarHover = Color(0xFF1A1E38);
  static const Color sidebarText = Color(0xFFB4B8D4);
  static const Color sidebarMuted = Color(0xFF6B7096);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF4F5FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSubtle = Color(0xFFF0F1F8);
  static const Color lightBorder = Color(0xFFE5E7F0);
  static const Color lightBorderStrong = Color(0xFFD3D6E4);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF4B5470);
  static const Color lightTextTertiary = Color(0xFF8A91A8);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0A0C16);
  static const Color darkSurface = Color(0xFF121528);
  static const Color darkSubtle = Color(0xFF1A1E35);
  static const Color darkBorder = Color(0xFF242944);
  static const Color darkBorderStrong = Color(0xFF323858);
  static const Color darkTextPrimary = Color(0xFFEDEEF7);
  static const Color darkTextSecondary = Color(0xFFA6ABC6);
  static const Color darkTextTertiary = Color(0xFF6D7393);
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
    required this.brand,
    required this.brandSoft,
    required this.positive,
    required this.warning,
    required this.danger,
    required this.info,
    required this.shadow,
  });

  final Color background;
  final Color subtle;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color brand;
  final Color brandSoft;
  final Color positive;
  final Color warning;
  final Color danger;
  final Color info;
  final Color shadow;

  /// Soft, coloured elevation for cards that should feel lifted.
  List<BoxShadow> get softShadow => [
    BoxShadow(color: shadow, blurRadius: 14, offset: const Offset(0, 3)),
  ];

  static const light = AppPalette(
    background: AppColors.lightBackground,
    subtle: AppColors.lightSubtle,
    border: AppColors.lightBorder,
    borderStrong: AppColors.lightBorderStrong,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    brand: AppColors.brand,
    brandSoft: Color(0xFFEEECFF),
    positive: AppColors.accent,
    warning: AppColors.warning,
    danger: AppColors.danger,
    info: AppColors.info,
    shadow: Color(0x0F1E1B4B),
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    subtle: AppColors.darkSubtle,
    border: AppColors.darkBorder,
    borderStrong: AppColors.darkBorderStrong,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    brand: AppColors.brandOnDark,
    brandSoft: Color(0xFF262357),
    positive: AppColors.accentDark,
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
    info: Color(0xFF38BDF8),
    shadow: Color(0x40000000),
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
      brand: l(brand, other.brand),
      brandSoft: l(brandSoft, other.brandSoft),
      positive: l(positive, other.positive),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      shadow: l(shadow, other.shadow),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
