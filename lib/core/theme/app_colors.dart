import 'package:flutter/material.dart';

/// AtlasIMS colour tokens, taken from the ATLAS Software Nepal brand.
///
/// - Deep green #0B3D2C: headers, headings, primary actions and every dark
///   surface (sidebar, totals, the dark theme).
/// - Gold #FFD700: the accent, used only on deep green.
/// - Pearl #F8F8F5: the light background.
///
/// Everything else is a quiet neutral. Status colours are muted and appear
/// only where they carry meaning (stock level, payment state).
abstract final class AppColors {
  // Brand
  static const Color green = Color(0xFF0B3D2C);
  static const Color greenHover = Color(0xFF114A36);
  static const Color greenLine = Color(0xFF1E5843);
  static const Color greenTint = Color(0xFFE8EFEA);
  static const Color gold = Color(0xFFFFD700);
  static const Color pearl = Color(0xFFF8F8F5);

  /// Primary action colour in light mode.
  static const Color brand = green;
  static const Color brandDeep = green;
  static const Color brandViolet = green;

  /// Primary action colour on dark backgrounds.
  static const Color brandOnDark = gold;

  /// Kept for older call sites: a flat fill, not a gradient.
  static const LinearGradient brandGradient = LinearGradient(
    colors: [green, green],
  );
  static const LinearGradient moneyGradient = LinearGradient(
    colors: [green, green],
  );

  // Money in / positive
  static const Color accent = Color(0xFF1D7A4A);
  static const Color accentDark = Color(0xFF6BCB93);

  // Legacy aliases kept so existing call sites compile.
  static const Color ink = Color(0xFF17211C);
  static const Color primary = brand;
  static const Color primaryLight = greenHover;
  static const Color primaryDark = brandOnDark;
  static const Color secondary = accent;
  static const Color secondaryDark = accentDark;

  // Status (muted on purpose)
  static const Color success = accent;
  static const Color warning = Color(0xFFB26B00);
  static const Color danger = Color(0xFFC0362C);
  static const Color info = Color(0xFF2F6690);

  /// Calm tones for initials tiles and chart series: greens, olive and
  /// stone, so lists don't turn into a rainbow.
  static const List<Color> swatches = [
    Color(0xFF0B3D2C),
    Color(0xFF2F6B52),
    Color(0xFF5B7F3A),
    Color(0xFF8A6D1F),
    Color(0xFF4E6A73),
    Color(0xFF6B5B4B),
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

  // Sidebar: deep green in both modes, gold marks the current page.
  static const Color sidebar = green;
  static const Color sidebarHover = greenHover;
  static const Color sidebarText = Color(0xFFC9D6CF);
  static const Color sidebarMuted = Color(0xFF7F9A8C);

  // Light surfaces
  static const Color lightBackground = pearl;
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSubtle = Color(0xFFF1F2EE);
  static const Color lightBorder = Color(0xFFDFE3DE);
  static const Color lightBorderStrong = Color(0xFFC4CCC6);
  static const Color lightTextPrimary = Color(0xFF17211C);
  static const Color lightTextSecondary = Color(0xFF56635C);
  static const Color lightTextTertiary = Color(0xFF8A958F);

  // Dark surfaces: neutral charcoal. Green and gold are kept for
  // highlights only, never large fills.
  static const Color darkBackground = Color(0xFF111312);
  static const Color darkSurface = Color(0xFF1A1C1B);
  static const Color darkSubtle = Color(0xFF232624);
  static const Color darkBorder = Color(0xFF2E3230);
  static const Color darkBorderStrong = Color(0xFF3E4340);
  static const Color darkTextPrimary = pearl;
  static const Color darkTextSecondary = Color(0xFFB6BBB8);
  static const Color darkTextTertiary = Color(0xFF828884);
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
    required this.heading,
    required this.brand,
    required this.onBrand,
    required this.brandSoft,
    required this.positive,
    required this.warning,
    required this.danger,
    required this.info,
    required this.shadow,
    required this.navBg,
    required this.navHover,
    required this.navLine,
    required this.navText,
    required this.navMuted,
    required this.navStrong,
    required this.navAccent,
    required this.bannerBg,
    required this.bannerText,
  });

  final Color background;
  final Color subtle;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Page and section headings: deep green on pearl, pearl on green.
  final Color heading;

  /// Primary action fill: deep green in light mode, gold in dark mode.
  final Color brand;

  /// Text and icons on [brand].
  final Color onBrand;
  final Color brandSoft;
  final Color positive;
  final Color warning;
  final Color danger;
  final Color info;
  final Color shadow;

  // Navigation (sidebar / bottom bar). Light mode keeps it white with green
  // only on the selected item; dark mode is charcoal with gold on the selected item.
  final Color navBg;
  final Color navHover;
  final Color navLine;
  final Color navText;
  final Color navMuted;
  final Color navStrong;
  final Color navAccent;

  // Top notice bar (trial days, updates).
  final Color bannerBg;
  final Color bannerText;

  /// No elevation in this design: surfaces are separated by hairlines.
  List<BoxShadow> get softShadow => const [];

  static const light = AppPalette(
    background: AppColors.lightBackground,
    subtle: AppColors.lightSubtle,
    border: AppColors.lightBorder,
    borderStrong: AppColors.lightBorderStrong,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    heading: AppColors.green,
    brand: AppColors.green,
    onBrand: AppColors.pearl,
    brandSoft: AppColors.greenTint,
    positive: AppColors.accent,
    warning: AppColors.warning,
    danger: AppColors.danger,
    info: AppColors.info,
    shadow: Color(0x00000000),
    navBg: AppColors.lightSurface,
    navHover: AppColors.lightSubtle,
    navLine: AppColors.lightBorder,
    navText: AppColors.lightTextSecondary,
    navMuted: AppColors.lightTextTertiary,
    navStrong: AppColors.lightTextPrimary,
    navAccent: AppColors.green,
    bannerBg: AppColors.lightSubtle,
    bannerText: AppColors.lightTextPrimary,
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    subtle: AppColors.darkSubtle,
    border: AppColors.darkBorder,
    borderStrong: AppColors.darkBorderStrong,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    heading: AppColors.pearl,
    brand: AppColors.gold,
    onBrand: AppColors.green,
    brandSoft: Color(0xFF2B2915),
    positive: AppColors.accentDark,
    warning: Color(0xFFF2B84B),
    danger: Color(0xFFF0806F),
    info: Color(0xFF8CB8D8),
    shadow: Color(0x00000000),
    navBg: AppColors.darkSurface,
    navHover: AppColors.darkSubtle,
    navLine: AppColors.darkBorder,
    navText: AppColors.darkTextSecondary,
    navMuted: AppColors.darkTextTertiary,
    navStrong: AppColors.pearl,
    navAccent: AppColors.gold,
    bannerBg: AppColors.darkSubtle,
    bannerText: AppColors.pearl,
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
      heading: l(heading, other.heading),
      brand: l(brand, other.brand),
      onBrand: l(onBrand, other.onBrand),
      brandSoft: l(brandSoft, other.brandSoft),
      positive: l(positive, other.positive),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      shadow: l(shadow, other.shadow),
      navBg: l(navBg, other.navBg),
      navHover: l(navHover, other.navHover),
      navLine: l(navLine, other.navLine),
      navText: l(navText, other.navText),
      navMuted: l(navMuted, other.navMuted),
      navStrong: l(navStrong, other.navStrong),
      navAccent: l(navAccent, other.navAccent),
      bannerBg: l(bannerBg, other.bannerBg),
      bannerText: l(bannerText, other.bannerText),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
