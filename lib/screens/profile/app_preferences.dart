import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_preference.dart';

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

final walletBalanceHiddenProvider = Provider<bool>((ref) {
  return ref.watch(
    appPreferencesProvider.select((state) => state.value?.hideBalance ?? false),
  );
});

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.dark,
    this.hideBalance = false,
  });

  final ThemeMode themeMode;
  final bool hideBalance;
}

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  // Reuse the existing key so previously saved themes still load.
  static const storageKey = 'marketline.appearance.v1';
  bool _saving = false;

  @override
  Future<AppPreferences> build() async {
    final data = await ref.watch(localStoreProvider).read(storageKey);
    return AppPreferences(
      themeMode: switch (data?['theme']) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      hideBalance: data?['hideBalance'] == true,
    );
  }

  Future<void> save({ThemeMode? themeMode, bool? hideBalance}) async {
    if (_saving) {
      throw StateError('A preference change is already being saved.');
    }
    _saving = true;
    try {
      final current = state.isLoading
          ? await future
          : state.value ?? const AppPreferences();
      final next = AppPreferences(
        themeMode: themeMode ?? current.themeMode,
        hideBalance: hideBalance ?? current.hideBalance,
      );
      if (next.themeMode == current.themeMode &&
          next.hideBalance == current.hideBalance &&
          state.hasValue) {
        return;
      }
      await ref.read(localStoreProvider).write(storageKey, {
        'theme': next.themeMode.name,
        'hideBalance': next.hideBalance,
      });
      if (ref.mounted) state = AsyncData(next);
    } finally {
      _saving = false;
    }
  }
}
