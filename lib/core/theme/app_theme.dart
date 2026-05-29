import 'package:flutter/material.dart';
import 'package:nukkitok/core/theme/app_fonts.dart';

class AppTheme {
  static const Color background = Color(0xFF0D0D0D);
  static const Color surface = Color(0xFF1A1A1A);
  static const Color primary = Color(0xFFFF2D55);
  static const Color accent = Color(0xFFFF6B6B);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB3B3B3);
  static const Color overlay = Color(0x99000000);

  static TextTheme get _textTheme {
    return TextTheme(
      displayLarge: AppFonts.japaneseStyle(
        fontSize: 32,
        color: textPrimary,
      ),
      displayMedium: AppFonts.japaneseStyle(
        fontSize: 28,
        color: textPrimary,
      ),
      headlineMedium: AppFonts.japaneseStyle(
        fontSize: 22,
        color: textPrimary,
      ),
      titleLarge: AppFonts.japaneseStyle(
        fontSize: 18,
        color: textPrimary,
      ),
      titleMedium: AppFonts.satoshiStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
      bodyLarge: AppFonts.satoshiStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        height: 1.5,
      ),
      bodyMedium: AppFonts.satoshiStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        height: 1.45,
      ),
      bodySmall: AppFonts.satoshiStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        height: 1.4,
      ),
      labelLarge: AppFonts.satoshiStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
    );
  }

  static ThemeData get darkTheme {
    final textTheme = _textTheme;

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      fontFamily: AppFonts.satoshi,
      fontFamilyFallback: const [AppFonts.notoSansJp],
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: surface,
        onPrimary: textPrimary,
        onSecondary: textPrimary,
        onSurface: textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        titleTextStyle: AppFonts.japaneseStyle(
          fontSize: 18,
          color: textPrimary,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: AppFonts.japaneseStyle(fontSize: 11),
        unselectedLabelStyle: AppFonts.japaneseStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: AppFonts.satoshiStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        subtitleTextStyle: AppFonts.satoshiStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: textSecondary,
          height: 1.4,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: AppFonts.satoshiStyle(color: textPrimary),
      ),
      useMaterial3: true,
    );
  }
}
