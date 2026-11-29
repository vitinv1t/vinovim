import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vinovim/core/utils/json.dart';

/// Overridden in `main()` with the instance loaded before `runApp`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('SharedPreferences não foi inicializado.'),
);

final localStoreProvider =
    Provider<LocalStore>((ref) => LocalStore(ref.watch(sharedPreferencesProvider)));

/// Small JSON-on-SharedPreferences store used in offline/local mode and for
/// device preferences.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  List<JsonMap> readList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return const [];
    try {
      return jsonMaps(jsonDecode(raw));
    } on FormatException {
      return const [];
    }
  }

  Future<void> writeList(String key, List<JsonMap> items) =>
      _prefs.setString(key, jsonEncode(items));

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  bool? getBool(String key) => _prefs.getBool(key);
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<void> remove(String key) => _prefs.remove(key);
}
