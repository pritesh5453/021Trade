import 'package:flutter/material.dart';

@immutable
class DeskColors {
  const DeskColors({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.outline,
    required this.text,
    required this.muted,
    required this.gain,
    required this.loss,
    required this.blue,
    required this.onGain,
    required this.onLoss,
    required this.selected,
  });

  static const dark = DeskColors(
    background: Color(0xFF0C111B),
    surface: Color(0xFF121B29),
    elevated: Color(0xFF192536),
    outline: Color(0xFF27364A),
    text: Color(0xFFF1F5FB),
    muted: Color(0xFF9CAEC5),
    gain: Color(0xFF60E6AA),
    loss: Color(0xFFFF8E9A),
    blue: Color(0xFF9FBFFF),
    onGain: Color(0xFF0C111B),
    onLoss: Color(0xFF0C111B),
    selected: Color(0xFF1B3D33),
  );

  static const light = DeskColors(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFF1F5F9),
    outline: Color(0xFFE2E8F0),
    text: Color(0xFF0F172A),
    muted: Color(0xFF64748B),
    gain: Color(0xFF16A34A),
    loss: Color(0xFFDC2626),
    blue: Color(0xFF0755EB),
    onGain: Color(0xFF07170C),
    onLoss: Colors.white,
    selected: Color(0xFFDCFCE7),
  );

  final Color background;
  final Color surface;
  final Color elevated;
  final Color outline;
  final Color text;
  final Color muted;
  final Color gain;
  final Color loss;
  final Color blue;
  final Color onGain;
  final Color onLoss;
  final Color selected;

  Color get onBlue => this == dark ? background : Colors.white;

  Color forChange(int value) => switch (value) {
    > 0 => gain,
    < 0 => loss,
    _ => muted,
  };
}

extension DeskTheme on BuildContext {
  DeskColors get deskColors => Theme.of(this).brightness == Brightness.dark
      ? DeskColors.dark
      : DeskColors.light;
}

const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildDeskTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = dark ? DeskColors.dark : DeskColors.light;
  final baseScheme = dark
      ? const ColorScheme.dark()
      : const ColorScheme.light();
  const radius = BorderRadius.all(Radius.circular(14));
  final border = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: colors.outline),
  );
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: baseScheme.copyWith(
      primary: colors.gain,
      onPrimary: colors.onGain,
      primaryContainer: colors.selected,
      onPrimaryContainer: dark ? colors.gain : const Color(0xFF14532D),
      secondary: colors.blue,
      secondaryContainer: dark ? colors.elevated : const Color(0xFFEAF1FF),
      onSecondaryContainer: dark ? colors.text : colors.blue,
      surface: colors.surface,
      surfaceContainer: colors.elevated,
      surfaceContainerHigh: colors.elevated,
      onSurface: colors.text,
      onSurfaceVariant: colors.muted,
      outline: colors.outline,
      outlineVariant: colors.outline,
      error: colors.loss,
      onError: colors.onLoss,
    ),
    scaffoldBackgroundColor: colors.background,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      foregroundColor: colors.text,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.blue.withValues(alpha: .14),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.blue
              : colors.muted,
        ),
      ),
      height: 68,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? colors.text
              : colors.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          fontSize: 11,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.outline,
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
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colors.gain),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surface),
    dialogTheme: DialogThemeData(backgroundColor: colors.surface),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline),
      ),
      shadowColor: Colors.black.withValues(alpha: dark ? .50 : .20),
      elevation: 8,
      menuPadding: const EdgeInsets.symmetric(vertical: 6),
      position: PopupMenuPosition.under,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.elevated,
      contentTextStyle: TextStyle(color: colors.text),
      behavior: SnackBarBehavior.floating,
    ),
  );
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        color: colors.text,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -.4,
        color: colors.text,
      ),
      labelMedium: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: .55,
        color: colors.muted,
      ),
    ),
  );
}
