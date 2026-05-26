import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Builds both dark and light themes from the Material 3 seed color.
class AppTheme {
  AppTheme._();

  // ─────────────────────────────────────────────
  //  Spacing scale
  // ─────────────────────────────────────────────
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;

  static const double radius = 16;
  static const double radiusLg = 24;
  static const double radiusXl = 32;

  // ─────────────────────────────────────────────
  //  Dark Theme
  // ─────────────────────────────────────────────
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      surfaceContainerHighest: AppColors.darkSurfaceContainer,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineVariant,
      error: AppColors.coral,
    );

    return _buildTheme(colorScheme, Brightness.dark);
  }

  // ─────────────────────────────────────────────
  //  Light Theme
  // ─────────────────────────────────────────────
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.light,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightTextPrimary,
      surfaceContainerHighest: AppColors.lightSurfaceContainer,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineVariant,
      error: AppColors.coral,
    );

    return _buildTheme(colorScheme, Brightness.light);
  }

  // ─────────────────────────────────────────────
  //  Shared builder
  // ─────────────────────────────────────────────
  static ThemeData _buildTheme(ColorScheme cs, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final textTheme = AppTypography.textTheme.apply(
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: cs,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      textTheme: textTheme,

      // ── AppBar ──
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: cs.onSurface),
        iconTheme: IconThemeData(color: cs.onSurface),
      ),

      // ── Cards ──
      cardTheme: CardTheme(
        color: isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurface,
        elevation: isDark ? 0 : 1,
        shadowColor: isDark ? Colors.transparent : cs.shadow.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: isDark
              ? BorderSide(color: AppColors.darkOutlineVariant.withOpacity(0.6))
              : BorderSide.none,
        ),
      ),

      // ── Input fields ──
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? AppColors.darkTextHint : AppColors.lightTextHint,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: s16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(
            color: isDark
                ? AppColors.darkOutlineVariant.withOpacity(0.5)
                : AppColors.lightOutline.withOpacity(0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: cs.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: cs.error, width: 1.5),
        ),
      ),

      // ── Elevated buttons ──
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: s32, vertical: s16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── Text buttons ──
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── Outlined buttons ──
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.primary,
          side: BorderSide(color: cs.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: s32, vertical: s16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── FAB ──
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),

      // ── Drawer ──
      drawerTheme: DrawerThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
      ),

      // ── Divider ──
      dividerTheme: DividerThemeData(
        color: isDark ? AppColors.darkOutlineVariant : AppColors.lightOutlineVariant,
        thickness: 0.5,
      ),

      // ── SnackBar ──
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceBright : AppColors.lightSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: cs.onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s12)),
        behavior: SnackBarBehavior.floating,
      ),

      // ── Dialog ──
      dialogTheme: DialogTheme(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXl)),
        titleTextStyle: textTheme.headlineSmall?.copyWith(color: cs.onSurface),
      ),

      // ── Chip ──
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer,
        side: BorderSide(
          color: isDark
              ? AppColors.darkOutlineVariant.withOpacity(0.5)
              : AppColors.lightOutline.withOpacity(0.4),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s12)),
        labelStyle: textTheme.bodySmall,
      ),

      // ── Bottom sheet ──
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}
