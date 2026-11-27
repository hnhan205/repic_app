import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color primaryLight = Color(0xFF18181B);
  static const Color primaryDark = Color(0xFFFAFAFA);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color uncategorizedBorderColor = Color(0xFF71717A);

  static const List<int> categoryColorPalette = [
    0xFF2563EB, // Blue
    0xFF0284C7, // Sky
    0xFF0891B2, // Cyan
    0xFF0D9488, // Teal
    0xFF16A34A, // Green
    0xFF65A30D, // Lime
    0xFFCA8A04, // Yellow
    0xFFD97706, // Amber
    0xFFEA580C, // Orange
    0xFFDC2626, // Red
    0xFFE11D48, // Rose
    0xFFDB2777, // Pink
    0xFFC026D3, // Fuchsia
    0xFF9333EA, // Purple
    0xFF7C3AED, // Violet
    0xFF4F46E5, // Indigo
    0xFF475569, // Slate
    0xFF57534E, // Stone
    0xFF92400E, // Brown
    0xFF059669, // Emerald
  ];

  static ThemeData get lightTheme {
    const surface = Color(0xFFF4F4F5);
    const card = Color(0xFFFFFFFF);
    const border = Color(0xFFE4E4E7);
    const textPrimary = Color(0xFF09090B);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryLight,
      brightness: Brightness.light,
      primary: primaryLight,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      cardColor: card,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryLight,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    const surface = Color(0xFF09090B);
    const card = Color(0xFF18181B);
    const border = Color(0xFF27272A);
    const textPrimary = Color(0xFFFAFAFA);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryDark,
      brightness: Brightness.dark,
      primary: primaryDark,
      onPrimary: surface,
      surface: surface,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      cardColor: card,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryDark,
        foregroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}
