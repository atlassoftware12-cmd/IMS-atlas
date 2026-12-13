import 'package:atlasims/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Convenient [BuildContext] helpers for theme, layout breakpoints, and feedback.
extension ContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => theme.colorScheme;
  TextTheme get textTheme => theme.textTheme;
  Size get screenSize => MediaQuery.sizeOf(this);

  bool get isMobile => screenSize.width < 600;
  bool get isTablet => screenSize.width >= 600 && screenSize.width < 1024;
  bool get isDesktop => screenSize.width >= 1024;

  void showSuccessSnackBar(String message) => _toast(
    message,
    Icons.check_circle_rounded,
    theme.brightness == Brightness.dark
        ? AppColors.accent
        : AppColors.accentDark,
  );

  void showErrorSnackBar(String message) =>
      _toast(message, Icons.error_rounded, const Color(0xFFFF8A80));

  /// One toast style for all feedback: inverse surface, status shown by a
  /// small icon rather than by flooding the bar with colour.
  void _toast(String message, IconData icon, Color iconColor) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
