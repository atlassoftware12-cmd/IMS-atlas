import 'package:flutter/material.dart';

/// Semantic color palette for AtlasIMS by Atlas Software Nepal.
abstract final class AppColors {
  // Brand & Primary
  static const Color primary = Color(0xFF0F3D5E);
  static const Color primaryLight = Color(0xFF1E5F8A);
  static const Color primaryDark = Color(0xFF38BDF8);

  // Secondary / POS Action Accent
  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryDark = Color(0xFF2DD4BF);

  // Semantic Status
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  // Light Surfaces
  static const Color lightBackground = Color(0xFFF4F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Dark Surfaces
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF162032);
  static const Color darkBorder = Color(0xFF293548);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
}
