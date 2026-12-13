import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

/// Spacing and radius scale (4pt grid). Use these instead of ad-hoc numbers.
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 6;
  static const double radius = 8;
  static const double radiusLg = 12;

  /// Max width for reading-heavy content (forms, settings).
  static const double formMaxWidth = 720;
}

/// Light and dark Material 3 themes for AtlasIMS.
abstract final class AppTheme {
  static ThemeData get lightTheme => _build(
    brightness: Brightness.light,
    palette: AppPalette.light,
    surface: AppColors.lightSurface,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.accent,
  );

  static ThemeData get darkTheme => _build(
    brightness: Brightness.dark,
    palette: AppPalette.dark,
    surface: AppColors.darkSurface,
    primary: AppColors.primaryDark,
    onPrimary: AppColors.ink,
    secondary: AppColors.accentDark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required AppPalette palette,
    required Color surface,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: palette.subtle,
      onPrimaryContainer: palette.textPrimary,
      secondary: secondary,
      onSecondary: isDark ? AppColors.ink : Colors.white,
      secondaryContainer: secondary.withValues(alpha: isDark ? 0.18 : 0.10),
      onSecondaryContainer: secondary,
      tertiary: palette.warning,
      onTertiary: Colors.white,
      error: palette.danger,
      onError: Colors.white,
      errorContainer: palette.danger.withValues(alpha: 0.10),
      onErrorContainer: palette.danger,
      surface: surface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerLowest: surface,
      surfaceContainerLow: palette.background,
      surfaceContainer: palette.subtle,
      surfaceContainerHigh: palette.subtle,
      surfaceContainerHighest: palette.subtle,
      outline: palette.border,
      outlineVariant: palette.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: isDark ? AppColors.lightSurface : AppColors.ink,
      onInverseSurface: isDark ? AppColors.ink : Colors.white,
      inversePrimary: isDark ? AppColors.ink : Colors.white,
      surfaceTint: Colors.transparent,
    );

    final text = AppTypography.textTheme(
      palette.textPrimary,
      palette.textSecondary,
      tertiary: palette.textTertiary,
    );

    final radius = BorderRadius.circular(AppSpace.radius);
    final roundedRect = RoundedRectangleBorder(borderRadius: radius);
    OutlineInputBorder inputBorder(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: c, width: w),
        );

    const buttonSize = Size(0, 40);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 16);
    final buttonText = text.labelLarge;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      dividerColor: palette.border,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      extensions: [palette],
      iconTheme: IconThemeData(color: palette.textSecondary, size: 20),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 64,
        titleSpacing: AppSpace.xl,
        titleTextStyle: text.headlineSmall,
        iconTheme: IconThemeData(color: palette.textSecondary, size: 20),
        actionsIconTheme: IconThemeData(color: palette.textSecondary, size: 20),
        shape: Border(bottom: BorderSide(color: palette.border)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
          side: BorderSide(color: palette.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        minVerticalPadding: AppSpace.sm,
        iconColor: palette.textSecondary,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        shape: roundedRect,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: 12,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: palette.textTertiary),
        labelStyle: text.bodyMedium,
        floatingLabelStyle: text.labelMedium,
        helperStyle: text.labelSmall,
        prefixIconColor: palette.textTertiary,
        suffixIconColor: palette.textTertiary,
        border: inputBorder(palette.borderStrong),
        enabledBorder: inputBorder(palette.borderStrong),
        focusedBorder: inputBorder(palette.textPrimary, 1.5),
        errorBorder: inputBorder(palette.danger),
        focusedErrorBorder: inputBorder(palette.danger, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: palette.subtle,
          disabledForegroundColor: palette.textTertiary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: 0,
          shape: roundedRect,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: 0,
          shape: roundedRect,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          backgroundColor: surface,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          side: BorderSide(color: palette.borderStrong),
          shape: roundedRect,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          textStyle: buttonText,
          shape: roundedRect,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.textSecondary,
          minimumSize: const Size(40, 40),
          shape: roundedRect,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedTextStyle: buttonText,
        shape: roundedRect,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: palette.textPrimary,
        secondarySelectedColor: palette.textPrimary,
        disabledColor: palette.subtle,
        labelStyle: text.labelMedium?.copyWith(color: palette.textSecondary),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: onPrimary),
        side: BorderSide(color: palette.border),
        checkmarkColor: onPrimary,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: palette.textSecondary,
          selectedBackgroundColor: palette.subtle,
          selectedForegroundColor: palette.textPrimary,
          side: BorderSide(color: palette.borderStrong),
          textStyle: text.labelMedium,
          shape: roundedRect,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.radiusLg + 2),
          side: BorderSide(color: palette.border),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        barrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.32),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: palette.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        actionTextColor: colorScheme.onInverseSurface,
        elevation: 0,
        shape: roundedRect,
        width: 420,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        ),
        textStyle: text.labelSmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        waitDuration: const Duration(milliseconds: 400),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: text.bodyMedium?.copyWith(color: palette.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: palette.border),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: palette.border),
            ),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: text.bodyMedium?.copyWith(color: palette.textPrimary),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.textPrimary,
        unselectedLabelColor: palette.textTertiary,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
        indicatorColor: palette.textPrimary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: palette.border,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.textPrimary,
        linearTrackColor: palette.subtle,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onPrimary : surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? primary : palette.borderStrong,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : null,
        ),
        checkColor: WidgetStatePropertyAll(onPrimary),
        side: BorderSide(color: palette.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? primary : palette.borderStrong,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: palette.subtle,
        indicatorShape: roundedRect,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall?.copyWith(
            color: s.contains(WidgetState.selected)
                ? palette.textPrimary
                : palette.textTertiary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected)
                ? palette.textPrimary
                : palette.textTertiary,
          ),
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: palette.subtle,
        indicatorShape: roundedRect,
        tileHeight: 44,
        labelTextStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    );
  }
}
