import 'package:flutter/material.dart';

/// GeminiChat AI — Design Tokens
/// Seed color: deep indigo #3D38C9
/// Supports light & dark mode via Material 3 ColorScheme.fromSeed
class AppColors {
  AppColors._();

  // ── Seed ──
  static const Color seed = Color(0xFF3D38C9);

  // ── Brand palette ──
  static const Color indigo = Color(0xFF3D38C9);
  static const Color indigoLight = Color(0xFF6C63FF);
  static const Color indigoDark = Color(0xFF2A2699);
  static const Color cyan = Color(0xFF00D9FF);
  static const Color cyanLight = Color(0xFF5CE6FF);
  static const Color emerald = Color(0xFF00C48C);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color amber = Color(0xFFFFBE21);

  // ── Dark mode surfaces ──
  static const Color darkBg = Color(0xFF0B0F1A);
  static const Color darkSurface = Color(0xFF121829);
  static const Color darkSurfaceContainer = Color(0xFF1A2035);
  static const Color darkSurfaceBright = Color(0xFF232A42);
  static const Color darkOutline = Color(0xFF2E3550);
  static const Color darkOutlineVariant = Color(0xFF1E2540);

  // ── Light mode surfaces ──
  static const Color lightBg = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFF0F1F7);
  static const Color lightSurfaceBright = Color(0xFFE8EAF2);
  static const Color lightOutline = Color(0xFFD0D3E0);
  static const Color lightOutlineVariant = Color(0xFFE2E4EE);

  // ── Text (dark mode) ──
  static const Color darkTextPrimary = Color(0xFFF0F0F8);
  static const Color darkTextSecondary = Color(0xFF9095B0);
  static const Color darkTextHint = Color(0xFF5A6080);

  // ── Text (light mode) ──
  static const Color lightTextPrimary = Color(0xFF101428);
  static const Color lightTextSecondary = Color(0xFF5A5F78);
  static const Color lightTextHint = Color(0xFF9095A8);

  // ── Chat bubbles (dark) ──
  static const Color darkUserBubble = Color(0xFF3D38C9);
  static const Color darkModelBubble = Color(0xFF1A2035);

  // ── Chat bubbles (light) ──
  static const Color lightUserBubble = Color(0xFF3D38C9);
  static const Color lightModelBubble = Color(0xFFF0F1F7);

  // ── Gradients ──
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, Color(0xFF6C63FF)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, cyan],
  );

  static const LinearGradient darkBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0F1428), darkBg],
  );

  static const LinearGradient lightBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEEEFF8), lightBg],
  );
}
