import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/theme.dart';
import 'utils/bottom_navbar.dart';
import 'screens/profile/app_preferences.dart';
import 'utils/splash_screen.dart';

void main() {
  runApp(ProviderScope(retry: (_, _) => null, child: const MarketlineApp()));
}

class MarketlineApp extends ConsumerWidget {
  const MarketlineApp({super.key});

  static final _lightTheme = buildDeskTheme(Brightness.light);
  static final _darkTheme = buildDeskTheme(Brightness.dark);

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    title: '021Trade',
    theme: _lightTheme,
    darkTheme: _darkTheme,
    themeMode: ref.watch(
      appPreferencesProvider.select(
        (state) => state.value?.themeMode ?? ThemeMode.dark,
      ),
    ),
    debugShowCheckedModeBanner: false,
    home: const StartupScreen(child: DeskNavigation()),
  );
}
