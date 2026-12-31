import 'package:flutter/material.dart';

/// Shared design tokens for Sakshi Vani ("The Sacred Gallery").
/// Use these tokens instead of scattering raw hex colors, spacing, or radii.
abstract final class AppColors {
  static const Color primary = Color(0xFF93452B);
  static const Color primaryDarkText = Color(0xFFE39E84); // 8.34:1 on #1A1210
  static const Color amberAccent = Color(0xFFC17D3C); // decorative/large UI only (3.19:1 on cream)
  static const Color amberTextLight = Color(0xFF8C5319); // AA-safe dark amber text on cream
  static const Color plum = Color(0xFF76546A);
  static const Color steel = Color(0xFF4A6FA5);

  static const Color creamSurface = Color(0xFFFCF9F4);
  static const Color creamCard = Color(0xFFFDF7F2);
  static const Color creamBorder = Color(0xFFEEDDD0);
  static const Color creamTrack = Color(0xFFECE2D9);
  static const Color inkDark = Color(0xFF2D1A0E);
  static const Color inkMuted = Color(0xFF6B3D25);

  static const Color darkSurface = Color(0xFF1A1210);
  static const Color darkCard = Color(0xFF2B1E19);
  static const Color darkTrack = Color(0xFF281C18);
  static const Color darkInk = Color(0xFFF4EAE2);
  static const Color darkInkMuted = Color(0xFFCBB6AA);

  /// Returns a contrast-safe primary foreground color for the active theme.
  static Color safePrimaryText(Brightness brightness) =>
      brightness == Brightness.dark ? primaryDarkText : primary;
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 16;
  static const double card = 22;
  static const double pill = 100;
}
