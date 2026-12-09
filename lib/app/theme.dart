import 'package:flutter/material.dart';

abstract final class DeskColors {
  static const background = Color(0xFF0C111B);
  static const surface = Color(0xFF121B29);
  static const elevated = Color(0xFF192536);
  static const outline = Color(0xFF27364A);
  static const text = Color(0xFFF1F5FB);
  static const muted = Color(0xFF9CAEC5);
  static const gain = Color(0xFF60E6AA);
  static const loss = Color(0xFFFF8E9A);
  static const blue = Color(0xFF9FBFFF);

  static Color forChange(int value) => switch (value) {
    > 0 => gain,
    < 0 => loss,
    _ => muted,
  };
}

const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildDeskTheme() {
  const radius = BorderRadius.all(Radius.circular(14));
  const border = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: DeskColors.outline),
  );
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: DeskColors.gain,
      onPrimary: DeskColors.background,
      primaryContainer: Color(0xFF18382E),
      onPrimaryContainer: DeskColors.gain,
      secondary: DeskColors.blue,
      surface: DeskColors.surface,
      onSurface: DeskColors.text,
      onSurfaceVariant: DeskColors.muted,
      outline: DeskColors.outline,
      error: DeskColors.loss,
    ),
    scaffoldBackgroundColor: DeskColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: DeskColors.background,
      foregroundColor: DeskColors.text,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: DeskColors.surface,
      indicatorColor: Color(0xFF1B3D33),
      height: 68,
    ),
    dividerTheme: const DividerThemeData(
      color: DeskColors.outline,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: DeskColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: DeskColors.gain),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: DeskColors.elevated,
      contentTextStyle: TextStyle(color: DeskColors.text),
      behavior: SnackBarBehavior.floating,
    ),
  );
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      headlineLarge: const TextStyle(
        fontSize: 32,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        color: DeskColors.text,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -.4,
        color: DeskColors.text,
      ),
      labelMedium: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: .55,
        color: DeskColors.muted,
      ),
    ),
  );
}
