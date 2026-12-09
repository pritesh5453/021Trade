import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local_store.dart';

final appearanceProvider =
    AsyncNotifierProvider<AppearanceController, ThemeMode>(
      AppearanceController.new,
    );

class AppearanceController extends AsyncNotifier<ThemeMode> {
  static const storageKey = 'marketline.appearance.v1';
  bool _saving = false;

  @override
  Future<ThemeMode> build() async {
    final data = await ref.watch(localStoreProvider).read(storageKey);
    return data?['theme'] == ThemeMode.light.name
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_saving) throw StateError('A theme change is already being saved.');
    if (mode == state.value) return;
    _saving = true;
    try {
      await ref.read(localStoreProvider).write(storageKey, {
        'theme': mode.name,
      });
      if (ref.mounted) state = AsyncData(mode);
    } finally {
      _saving = false;
    }
  }
}
