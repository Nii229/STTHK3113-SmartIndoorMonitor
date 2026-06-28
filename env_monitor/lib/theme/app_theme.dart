import 'package:flutter/material.dart';

class AppTheme {
  // ── Cream Palette ─────────────────────────────────────
  static const Color bg          = Color(0xFFFFF8ED);  // warm cream
  static const Color surface     = Color(0xFFFFFFFF);  // pure white cards
  static const Color surfaceWarm = Color(0xFFFDF3E3);  // warm white
  static const Color border      = Color(0xFFEDE0CC);  // soft champagne border

  // ── Accent — Champagne + Deep Brown ──────────────────
  static const Color brown       = Color(0xFF3C2A1E);  // deep espresso brown
  static const Color brownMid    = Color(0xFF7B5C45);  // mid brown
  static const Color brownLight  = Color(0xFFB08060);  // warm tan
  static const Color champagne   = Color(0xFFD4B896);  // champagne
  static const Color champLight  = Color(0xFFEDD9BC);  // light champagne
  static const Color gold        = Color(0xFFC4973A);  // warm gold

  // ── Status colours — muted, elegant ──────────────────
  static const Color safe        = Color(0xFF5A7A5A);  // muted sage green
  static const Color warning     = Color(0xFFB8860B);  // dark goldenrod
  static const Color danger      = Color(0xFF9B3A3A);  // muted burgundy

  // ── Text ──────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1E1410);  // near black brown
  static const Color textSecondary = Color(0xFF7B5C45);  // mid brown
  static const Color textTertiary  = Color(0xFFB08060);  // warm tan

  // ── Gradients ─────────────────────────────────────────
  static const LinearGradient champGradient = LinearGradient(
    colors: [Color(0xFFD4B896), Color(0xFFC4973A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient brownGradient = LinearGradient(
    colors: [Color(0xFF3C2A1E), Color(0xFF7B5C45)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient safeGradient = LinearGradient(
    colors: [Color(0xFF5A7A5A), Color(0xFF7A9A7A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient warnGradient = LinearGradient(
    colors: [Color(0xFFB8860B), Color(0xFFD4A01A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient critGradient = LinearGradient(
    colors: [Color(0xFF9B3A3A), Color(0xFFBF5A5A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  // ── Theme ─────────────────────────────────────────────
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.light(
      primary: brown,
      surface: surface,
      background: bg,
    ),
    fontFamily: 'Georgia',
  );

  // ── Alert helpers ─────────────────────────────────────
  static Color alertColor(String level) {
    switch (level) {
      case 'CRITICAL': return danger;
      case 'WARNING':  return warning;
      default:         return safe;
    }
  }

  static LinearGradient alertGradient(String level) {
    switch (level) {
      case 'CRITICAL': return critGradient;
      case 'WARNING':  return warnGradient;
      default:         return safeGradient;
    }
  }

  static String alertLabel(String level) {
    switch (level) {
      case 'CRITICAL': return 'Critical Alert';
      case 'WARNING':  return 'Warning';
      default:         return 'All Clear';
    }
  }

  static String alertSub(String level) {
    switch (level) {
      case 'CRITICAL': return 'Immediate attention required';
      case 'WARNING':  return 'Check environment conditions';
      default:         return 'Environment is comfortable';
    }
  }
}
