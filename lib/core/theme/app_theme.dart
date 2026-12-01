import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color canvasBg = Color(0xFFF3F5F8);
  static const Color corridorWhite = Color(0xFFFFFFFF);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color wallOuter = Color(0xFF94A3B8);
  static const Color wallInner = Color(0xFFCBD5E1);

  static const Color navyPrimary = Color(0xFF132347);
  static const Color routeBlue = Color(0xFF2563EB);
  static const Color routeBlueSoft = Color(0xFFEFF6FF);
  static const Color startEmerald = Color(0xFF10B981);
  static const Color targetCobalt = Color(0xFF1D4ED8);
  static const Color targetCoral = Color(0xFFE11D48);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Mimari oda dolguları ve ince duvar kenarlıkları
  static const Color roomFill = Color(0xFFFEF9E7);
  static const Color roomBorder = Color(0xFFF3E5AB);

  static const Color labFill = Color(0xFFEBF8F9);
  static const Color labBorder = Color(0xFFBCE3E6);

  static const Color officeFill = Color(0xFFFDF3EB);
  static const Color officeBorder = Color(0xFFF3D5BD);

  static const Color otherFill = Color(0xFFF3F0F9);
  static const Color otherBorder = Color(0xFFD8CFF0);

  static const Color commonFill = Color(0xFFE9EDF2);
  static const Color commonBorder = Color(0xFFCBD5E1);
}

class AppTheme {
  const AppTheme._();

  static const String fontText = 'SF Pro Text';
  static const String fontDisplay = 'SF Pro Display';
  static const List<String> fontFallbacks = [
    '-apple-system',
    'BlinkMacSystemFont',
    'Inter',
    'Roboto',
    'Segoe UI',
    'sans-serif',
  ];

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.routeBlue,
      brightness: Brightness.light,
      primary: AppColors.routeBlue,
      onPrimary: Colors.white,
      secondary: AppColors.navyPrimary,
      onSecondary: Colors.white,
      surface: AppColors.surfaceWhite,
      onSurface: AppColors.textPrimary,
      outline: AppColors.borderSubtle,
    );

    const baseTextTheme = TextTheme(
      titleLarge: TextStyle(
        fontFamily: fontDisplay,
        fontFamilyFallback: fontFallbacks,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontDisplay,
        fontFamilyFallback: fontFallbacks,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontText,
        fontFamilyFallback: fontFallbacks,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: fontText,
        fontFamilyFallback: fontFallbacks,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.25,
        color: AppColors.textSecondary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontText,
        fontFamilyFallback: fontFallbacks,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamily: fontText,
      fontFamilyFallback: fontFallbacks,
      textTheme: baseTextTheme,
      scaffoldBackgroundColor: AppColors.canvasBg,
      dividerColor: AppColors.borderSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: fontDisplay,
          fontFamilyFallback: fontFallbacks,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceWhite,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceWhite,
        selectedColor: AppColors.navyPrimary,
        disabledColor: AppColors.canvasBg,
        labelStyle: const TextStyle(
          fontFamily: fontText,
          fontFamilyFallback: fontFallbacks,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontText,
          fontFamilyFallback: fontFallbacks,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        side: const BorderSide(color: AppColors.borderSubtle),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.routeBlue;
          }
          return AppColors.wallInner;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navyPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navyPrimary,
          side: const BorderSide(color: AppColors.borderSubtle),
          backgroundColor: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navyPrimary,
        contentTextStyle: const TextStyle(
          fontFamily: fontText,
          fontFamilyFallback: fontFallbacks,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
