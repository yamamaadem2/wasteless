import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Primary Colors
  static const Color primary = Color(0xFF519A66);
  static const Color primaryLight = Color(0xFF6BA87A);
  static const Color primaryDark = Color(0xFF3D7451);
  static const Color primaryTint = Color(0xFFE8F5E9);

  // Accent
  static const Color accent = Color(0xFFF4A261);

  // Background & Surface
  static const Color background = Color(0xFFF5F7F9);
  static const Color surface = Color(0xFFFFFFFF);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE63946);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A2633);
  static const Color textSecondary = Color(0xFF6B7E8F);

  // Input Colors
  static const Color inputFill = Color(0xFFEDF1F4);
  static const Color inputBorder = Color(0xFFE2E8EE);
  static const Color disabled = Color(0xFFB0BEC5);

  // Border Color
  static const Color border = Color(0xFFE2E8EE);

  static const Color greenPrimary = Color(0xFF519A66);
  static const Color greenLight = Color(0xFF519A66);
}

class AppTextStyles {
  static TextStyle heading1(BuildContext context) {
    return GoogleFonts.playfairDisplay(
      fontSize: 28,
      fontWeight: FontWeight.bold,
      color: AppColors.textPrimary,
    );
  }

  static TextStyle heading2(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
  }

  static TextStyle heading3(BuildContext context) {
    return GoogleFonts.playfairDisplay(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: AppColors.textPrimary,
    );
  }

  static TextStyle subtitle(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 14,
      fontWeight: FontWeight.normal,
      color: AppColors.textSecondary,
    );
  }

  static TextStyle caption(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 12,
      fontWeight: FontWeight.normal,
      color: AppColors.textSecondary,
    );
  }

  static TextStyle body(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 15,
      fontWeight: FontWeight.normal,
      color: AppColors.textPrimary,
    );
  }

  static TextStyle label(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );
  }

  static TextStyle heading1White(BuildContext context) {
    return GoogleFonts.playfairDisplay(
      fontSize: 28,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    );
  }

  static TextStyle bodyWhite(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 15,
      fontWeight: FontWeight.normal,
      color: Colors.white,
    );
  }
}

class AppTheme {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: TextTheme(
        displayLarge: GoogleFonts.playfairDisplay(),
        displayMedium: GoogleFonts.playfairDisplay(),
        displaySmall: GoogleFonts.playfairDisplay(),
        bodyLarge: GoogleFonts.dmSans(),
        bodyMedium: GoogleFonts.dmSans(),
        bodySmall: GoogleFonts.dmSans(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          shadowColor: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
