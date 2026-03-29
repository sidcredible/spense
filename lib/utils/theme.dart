import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SpenseColors {
  SpenseColors._();

  // Background & Surface
  static const Color background = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceLight = Color(0xFF273548);
  static const Color border = Color(0xFF334155);

  // Brand
  static const Color primary = Color(0xFF059669);
  static const Color primaryLight = Color(0xFF10B981);
  static const Color accent = Color(0xFFF59E0B);

  // Semantic
  static const Color positive = Color(0xFF10B981);
  static const Color negative = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // Text
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Avatar mood colors
  static const Color moodThriving = Color(0xFF10B981);
  static const Color moodSteady = Color(0xFF3B82F6);
  static const Color moodCautious = Color(0xFFF59E0B);
  static const Color moodStressed = Color(0xFFEF4444);

  // Avatar face
  static const Color avatarSkin = Color(0xFFFFF1E6);
  static const Color avatarSkinShadow = Color(0xFFFFDFC2);
  static const Color avatarFeature = Color(0xFF1E293B);
}

class SpenseTheme {
  SpenseTheme._();

  static TextStyle _mono({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return GoogleFonts.dmMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static TextStyle monoAmount({double fontSize = 16, Color? color}) {
    return _mono(fontSize: fontSize, fontWeight: FontWeight.w500, color: color);
  }

  static ThemeData get darkTheme {
    final textTheme = TextTheme(
      displayLarge: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w700),
      displayMedium: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w700),
      displaySmall: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w600),
      headlineLarge: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w600),
      headlineMedium: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600),
      headlineSmall: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w500),
      titleLarge: GoogleFonts.workSans(fontSize: 18, fontWeight: FontWeight.w600),
      titleMedium: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w500),
      titleSmall: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w500),
      bodyLarge: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w400),
      bodyMedium: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w400),
      bodySmall: GoogleFonts.workSans(fontSize: 12, fontWeight: FontWeight.w400),
      labelLarge: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w500),
      labelMedium: GoogleFonts.workSans(fontSize: 12, fontWeight: FontWeight.w500),
      labelSmall: GoogleFonts.workSans(fontSize: 10, fontWeight: FontWeight.w500),
    );

    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: SpenseColors.background,
      colorScheme: const ColorScheme.dark(
        primary: SpenseColors.primary,
        secondary: SpenseColors.accent,
        surface: SpenseColors.surface,
        error: SpenseColors.negative,
        onPrimary: Colors.white,
        onSecondary: SpenseColors.background,
        onSurface: SpenseColors.textPrimary,
        onError: Colors.white,
        outline: SpenseColors.border,
      ),
      textTheme: textTheme.apply(
        bodyColor: SpenseColors.textPrimary,
        displayColor: SpenseColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: SpenseColors.background,
        foregroundColor: SpenseColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: SpenseColors.textPrimary,
        ),
      ),
      cardTheme: CardTheme(
        color: SpenseColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SpenseColors.border, width: 0.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SpenseColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SpenseColors.textPrimary,
          side: const BorderSide(color: SpenseColors.border),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SpenseColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SpenseColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SpenseColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SpenseColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.workSans(color: SpenseColors.textMuted),
      ),
      dividerColor: SpenseColors.border,
      dividerTheme: const DividerThemeData(
        color: SpenseColors.border,
        thickness: 0.5,
        space: 0,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SpenseColors.surface,
        selectedColor: SpenseColors.primary.withOpacity(0.15),
        labelStyle: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w500),
        side: const BorderSide(color: SpenseColors.border, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SpenseColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }
}
