// ============================================================
// app_theme.dart  — Professional Design System
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────────
  static const Color primary       = Color(0xFF0F2744); // Deep Navy
  static const Color primaryLight  = Color(0xFF1A3A5C);
  static const Color primaryLighter= Color(0xFF2558A0);
  static const Color accent        = Color(0xFFD4A017); // Premium Gold
  static const Color accentLight   = Color(0xFFF0C040);
  static const Color accentSoft    = Color(0xFFFFF3CD);

  // Status
  static const Color success       = Color(0xFF1B8A4E);
  static const Color successLight  = Color(0xFFD1FAE5);
  static const Color error         = Color(0xFFCC2936);
  static const Color errorLight    = Color(0xFFFFE4E6);
  static const Color warning       = Color(0xFFF59E0B);
  static const Color warningLight  = Color(0xFFFEF3C7);
  static const Color info          = Color(0xFF0EA5E9);
  static const Color infoLight     = Color(0xFFE0F2FE);

  // Light surfaces
  static const Color bgLight       = Color(0xFFEFF3F8); // Deepened for better contrast and glare reduction
  static const Color surfaceLight  = Color(0xFFFFFFFF);
  static const Color surface       = surfaceLight;

  static const Color cardLight     = Color(0xFFFFFFFF);
  static const Color borderLight   = Color(0xFFE2E8F0);
  static const Color dividerLight  = Color(0xFFE2E8F0);

  // Dark surfaces
  static const Color bgDark        = Color(0xFF060D1A);
  static const Color surfaceDark   = Color(0xFF0C1829);
  static const Color cardDark      = Color(0xFF112235);
  static const Color borderDark    = Color(0xFF1A3050);

  // Text
  static const Color textPrimary   = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted     = Color(0xFF94A3B8);

  // Role badge colors
  static const Color clientColor   = Color(0xFF1565C0);
  static const Color supplierColor = Color(0xFF1B8A4E);
  static const Color adminColor    = Color(0xFF7C3AED);

  // ── Typography ────────────────────────────────────────────────
  static TextTheme _buildTextTheme(Color base, Color muted) => TextTheme(
    displayLarge : GoogleFonts.cairo(fontSize: 32, fontWeight: FontWeight.w800, color: base, height: 1.2),
    displayMedium: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w700, color: base, height: 1.2),
    headlineLarge: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.w700, color: base),
    headlineMedium:GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w600, color: base),
    titleLarge   : GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700, color: base),
    titleMedium  : GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w600, color: base),
    bodyLarge    : GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w500, color: base),
    bodyMedium   : GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w400, color: muted),
    bodySmall    : GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w400, color: muted),
    labelLarge   : GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.3, color: base),
    labelMedium  : GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600, color: muted),
  );

  // ── Role Color Helper ─────────────────────────────────────────
  static Color roleColor(String role) {
    switch (role) {
      case 'admin':    return adminColor;
      case 'supplier': return supplierColor;
      default:         return clientColor;
    }
  }

  // ── LIGHT Theme ───────────────────────────────────────────────
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary      : primary,
      onPrimary    : Colors.white,
      primaryContainer: Color(0xFFD6E4FF),
      secondary    : accent,
      onSecondary  : Colors.white,
      secondaryContainer: accentSoft,
      surface      : surfaceLight,
      onSurface    : textPrimary,
      error        : error,
      onError      : Colors.white,
    ),
    scaffoldBackgroundColor: bgLight,
    textTheme: _buildTextTheme(textPrimary, textSecondary),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bgLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderLight, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderLight, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: error, width: 2),
      ),
      labelStyle: GoogleFonts.cairo(color: textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
      hintStyle : GoogleFonts.cairo(color: textMuted,     fontSize: 13),
      errorStyle: GoogleFonts.cairo(color: error,         fontSize: 12, fontWeight: FontWeight.w600),
      prefixIconColor: textSecondary,
      suffixIconColor: textSecondary,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor  : primary,
        foregroundColor  : Colors.white,
        disabledBackgroundColor: primary.withOpacity(0.4),
        minimumSize      : const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        shadowColor: Colors.transparent,
        textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor : primary,
        side            : const BorderSide(color: primary, width: 1.5),
        minimumSize     : const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor : surfaceLight,
      foregroundColor : textPrimary,
      elevation       : 0,
      scrolledUnderElevation: 1,
      shadowColor     : Colors.black12,
      centerTitle     : true,
      titleTextStyle  : GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
      iconTheme       : const IconThemeData(color: textPrimary),
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderLight, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: bgLight,
      selectedColor: primary.withOpacity(0.12),
      labelStyle: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: borderLight),
    ),
    dividerTheme: const DividerThemeData(color: dividerLight, thickness: 1, space: 1),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor  : surfaceLight,
      selectedItemColor: primary,
      unselectedItemColor: textMuted,
      elevation: 0,
      selectedLabelStyle  : GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w500),
      type: BottomNavigationBarType.fixed,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1E293B),
      contentTextStyle: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );

  // ── DARK Theme ────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary      : accentLight,
      onPrimary    : const Color(0xFF1A0A00),
      primaryContainer: primaryLight,
      secondary    : accent,
      onSecondary  : Colors.black,
      secondaryContainer: const Color(0xFF3A2800),
      surface      : cardDark,
      onSurface    : const Color(0xFFE2EAF4),
      error        : const Color(0xFFFF6B6B),
      onError      : Colors.black,
      outline      : borderDark,
    ),
    scaffoldBackgroundColor: bgDark,
    textTheme: _buildTextTheme(const Color(0xFFE2EAF4), const Color(0xFF94A3B8)),
    inputDecorationTheme: InputDecorationTheme(
      filled   : true,
      fillColor: const Color(0xFF0F1E33),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderDark, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderDark, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: accentLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 2),
      ),
      labelStyle: GoogleFonts.cairo(color: const Color(0xFF94A3B8), fontSize: 14, fontWeight: FontWeight.w600),
      hintStyle : GoogleFonts.cairo(color: const Color(0xFF475569), fontSize: 13),
      errorStyle: GoogleFonts.cairo(color: const Color(0xFFFF6B6B), fontSize: 12, fontWeight: FontWeight.w600),
      prefixIconColor: const Color(0xFF94A3B8),
      suffixIconColor: const Color(0xFF94A3B8),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.black,
        disabledBackgroundColor: accent.withOpacity(0.3),
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: const BorderSide(color: accent, width: 1.5),
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor : cardDark,
      foregroundColor : const Color(0xFFE2EAF4),
      elevation       : 0,
      scrolledUnderElevation: 0,
      centerTitle     : true,
      titleTextStyle  : GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700, color: const Color(0xFFE2EAF4)),
      iconTheme       : const IconThemeData(color: Color(0xFFE2EAF4)),
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderDark, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF0F1929),
      selectedColor: accent.withOpacity(0.2),
      labelStyle: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFFE2EAF4)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: borderDark),
    ),
    dividerTheme: const DividerThemeData(color: borderDark, thickness: 1, space: 1),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: cardDark,
      selectedItemColor: accent,
      unselectedItemColor: const Color(0xFF4A6080),
      elevation: 0,
      selectedLabelStyle  : GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w500),
      type: BottomNavigationBarType.fixed,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: Colors.black,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: cardDark,
      contentTextStyle: GoogleFonts.cairo(color: const Color(0xFFE2EAF4), fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
