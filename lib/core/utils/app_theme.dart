// ============================================================
// app_theme.dart
// Centralized design system for the Concrete Cost app.
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────────
  static const Color primary      = Color(0xFF1A3A5C); // Navy blue
  static const Color primaryLight = Color(0xFF2E5F8A);
  static const Color accent       = Color(0xFFE8A020); // Amber
  static const Color accentLight  = Color(0xFFFFC642);
  static const Color surface      = Color(0xFFFFFFFF); // True White for Day Mode
  static const Color background   = Color(0xFFF8F9FB);
  static const Color card         = Color(0xFFFFFFFF);
  static const Color error        = Color(0xFFD32F2F);
  static const Color success      = Color(0xFF2E7D32);
  static const Color textPrimary  = Color(0xFF111827);
  static const Color textSecondary= Color(0xFF4B5563);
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

  // ── Input Decoration (Ultra-Modern Sharp Edges) ───────────────
  static InputDecorationTheme get _inputTheme => InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF9FAFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: divider, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: divider, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: error, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: error, width: 2),
    ),
    labelStyle: GoogleFonts.cairo(color: textSecondary, fontSize: 14),
    hintStyle: GoogleFonts.cairo(color: textSecondary.withOpacity(0.5), fontSize: 14),
    errorStyle: GoogleFonts.cairo(color: error, fontSize: 12),
    prefixIconColor: textSecondary,
    suffixIconColor: textSecondary,
  );

  // ── ElevatedButton Theme (Professional Sharp Look) ────────────
  static ElevatedButtonThemeData get _buttonTheme => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 0,
      textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w600),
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

  // ── Main ThemeData (LIGHT) ───────────────────────────────────
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      onPrimary: Colors.white,
      secondary: accent,
      onSecondary: Colors.white,
      surface: surface,
      onSurface: textPrimary,
      error: error,
      onError: Colors.white,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: background,
    textTheme: _textTheme,
    inputDecorationTheme: _inputTheme,
    elevatedButtonTheme: _buttonTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.cairo(
        fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
      iconTheme: const IconThemeData(color: textPrimary),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: divider, width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(color: divider, thickness: 1),
  );

  // ── Main ThemeData (DARK) ────────────────────────────────────
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0D1117),
    cardColor: const Color(0xFF161B22),
    primaryColor: primary,
    colorScheme: const ColorScheme.dark(
      primary: primary,
      secondary: accent,
      surface: Color(0xFF161B22),
      onSurface: Colors.white,
      error: error,
    ),
    dividerColor: Colors.white.withValues(alpha: 0.1),
    textTheme: _textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1A1D23), // Deeper surface for inputs
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: accent, width: 1.5),
      ),
      labelStyle: GoogleFonts.cairo(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
      hintStyle: GoogleFonts.cairo(color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
      prefixIconColor: Colors.white.withValues(alpha: 0.5),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.black,
        minimumSize: const Size(double.infinity, 56),
        textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    dividerTheme: DividerThemeData(color: Colors.white.withValues(alpha: 0.1), thickness: 1),
  );
}
