import 'dart:async';
import 'dart:convert';

import 'package:assignment/core/app_preference.dart';

class MemoryStore implements LocalStore {
  final _data = <String, String>{};
  Completer<void>? writeGate;
  bool failWrites = false;

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final value = _data[key];
    return value == null ? null : jsonDecode(value) as Map<String, dynamic>;
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (failWrites) throw StateError('Storage unavailable');
    _data[key] = jsonEncode(value);
  }
}
