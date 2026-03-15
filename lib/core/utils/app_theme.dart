// ============================================================
// app_theme.dart
// Centralized design system for the Concrete Cost app.
//
// Reference:
//   - Material 3 theming: https://m3.material.io/
//   - Flutter ThemeData: https://api.flutter.dev/flutter/material/ThemeData-class.html
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────────
  static const Color primary      = Color(0xFF1A3A5C); // Navy blue — concrete steel
  static const Color primaryLight = Color(0xFF2E5F8A);
  static const Color accent       = Color(0xFFE8A020); // Amber — rebar/gold
  static const Color accentLight  = Color(0xFFFFC642);
  static const Color surface      = Color(0xFFF8F9FB);
  static const Color card         = Color(0xFFFFFFFF);
  static const Color error        = Color(0xFFD32F2F);
  static const Color success      = Color(0xFF2E7D32);
  static const Color textPrimary  = Color(0xFF1A1A2E);
  static const Color textSecondary= Color(0xFF6B7280);
  static const Color divider      = Color(0xFFE5E7EB);

  // Role badge colors
  static const Color clientColor   = Color(0xFF1565C0);
  static const Color supplierColor = Color(0xFF2E7D32);
  static const Color adminColor    = Color(0xFF6A1B9A);

  // ── Typography ────────────────────────────────────────────────
  static TextTheme get _textTheme => TextTheme(
    displayLarge: GoogleFonts.cairo(
        fontSize: 32, fontWeight: FontWeight.w700, color: textPrimary),
    displayMedium: GoogleFonts.cairo(
        fontSize: 26, fontWeight: FontWeight.w700, color: textPrimary),
    headlineLarge: GoogleFonts.cairo(
        fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary),
    headlineMedium: GoogleFonts.cairo(
        fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
    titleLarge: GoogleFonts.cairo(
        fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary),
    bodyLarge: GoogleFonts.cairo(fontSize: 15, color: textPrimary),
    bodyMedium: GoogleFonts.cairo(fontSize: 14, color: textSecondary),
    labelLarge: GoogleFonts.cairo(
        fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.5),
  );

  // ── Input Decoration ──────────────────────────────────────────
  static InputDecorationTheme get _inputTheme => InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF1F5F9),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: divider, width: 1.5),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: error, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: error, width: 2),
    ),
    labelStyle: GoogleFonts.cairo(color: textSecondary, fontSize: 14),
    hintStyle: GoogleFonts.cairo(color: textSecondary.withOpacity(0.7), fontSize: 14),
    errorStyle: GoogleFonts.cairo(color: error, fontSize: 12),
    prefixIconColor: textSecondary,
    suffixIconColor: textSecondary,
  );

  // ── ElevatedButton Theme ─────────────────────────────────────
  static ElevatedButtonThemeData get _buttonTheme => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  );

  // ── Main ThemeData ─────────────────────────────────────────────
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      surface: surface,
      error: error,
    ),
    scaffoldBackgroundColor: surface,
    textTheme: _textTheme,
    inputDecorationTheme: _inputTheme,
    elevatedButtonTheme: _buttonTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.cairo(
        fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
      iconTheme: const IconThemeData(color: textPrimary),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: divider),
      ),
    ),
  );

  // ── Role Color Helper ─────────────────────────────────────────
  static Color roleColor(String role) {
    switch (role) {
      case 'admin':    return adminColor;
      case 'supplier': return supplierColor;
      default:         return clientColor;
    }
  }
}
