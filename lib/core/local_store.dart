import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class LocalStore {
  Future<Map<String, dynamic>?> read(String key);
  Future<void> write(String key, Map<String, dynamic> value);
}

final localStoreProvider = Provider<LocalStore>(
  (ref) => PreferencesStore(SharedPreferencesAsync()),
);

class PreferencesStore implements LocalStore {
  PreferencesStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final data = await _preferences.getString(key);
    return data == null ? null : jsonDecode(data) as Map<String, dynamic>;
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) {
    return _preferences.setString(key, jsonEncode(value));
  }
}
