import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography system using Outfit (headings) + Inter (body).
class AppTypography {
  AppTypography._();

  static TextTheme get textTheme {
    final headingFont = GoogleFonts.outfitTextTheme();
    final bodyFont = GoogleFonts.interTextTheme();

    return TextTheme(
      // ── Display ──
      displayLarge: headingFont.displayLarge!.copyWith(
        fontSize: 57,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.5,
        height: 1.12,
      ),
      displayMedium: headingFont.displayMedium!.copyWith(
        fontSize: 45,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        height: 1.16,
      ),
      displaySmall: headingFont.displaySmall!.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        height: 1.22,
      ),

      // ── Headlines ──
      headlineLarge: headingFont.headlineLarge!.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.25,
      ),
      headlineMedium: headingFont.headlineMedium!.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.29,
      ),
      headlineSmall: headingFont.headlineSmall!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.33,
      ),

      // ── Titles ──
      titleLarge: headingFont.titleLarge!.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.27,
      ),
      titleMedium: bodyFont.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        height: 1.5,
      ),
      titleSmall: bodyFont.titleSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.43,
      ),

      // ── Body ──
      bodyLarge: bodyFont.bodyLarge!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.15,
        height: 1.5,
      ),
      bodyMedium: bodyFont.bodyMedium!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        height: 1.43,
      ),
      bodySmall: bodyFont.bodySmall!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        height: 1.33,
      ),

      // ── Labels ──
      labelLarge: bodyFont.labelLarge!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.43,
      ),
      labelMedium: bodyFont.labelMedium!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        height: 1.33,
      ),
      labelSmall: bodyFont.labelSmall!.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        height: 1.45,
      ),
    );
  }
}
