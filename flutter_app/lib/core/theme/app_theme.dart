import 'package:flutter/material.dart';

class AppTheme {
  static const bgDark = Color(0xFF141817);
  static const cardDark = Color(0xFF1D2421);
  static const surfaceDark = Color(0xFF29312D);
  static const accentLime = Color(0xFF75A982);
  static const textSecondary = Color(0xFFADB7B1);
  static const success = Color(0xFF7BC99A);
  static const warning = Color(0xFFE5B96F);
  static const danger = Color(0xFFE1847D);
  static const info = Color(0xFF7FAECC);
  static const outlineDark = Color(0xFF3A4640);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: accentLime,
        onPrimary: bgDark,
        secondary: accentLime,
        surface: cardDark,
        onSurface: Colors.white,
        surfaceContainerHighest: surfaceDark,
        onSurfaceVariant: textSecondary,
        outline: outlineDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: outlineDark),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: outlineDark),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accentLime, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentLime,
          foregroundColor: bgDark,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardDark,
        indicatorColor: accentLime.withValues(alpha: 0.22),
      ),
    );
  }
}
