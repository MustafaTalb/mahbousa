// تخزين مفتاح/قيمة على الجوال، ورا واجهة لحتى ينبدّل بالاختبارات.

import 'package:shared_preferences/shared_preferences.dart';

/// قراءة متزامنة (بعد التحميل) وكتابة غير متزامنة.
abstract interface class KeyValueStore {
  String? getString(String key);
  bool? getBool(String key);
  double? getDouble(String key);
  int? getInt(String key);
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
  Future<void> setDouble(String key, double value);
  Future<void> setInt(String key, int value);
  Future<void> remove(String key);
}

/// التخزين الحقيقي (shared_preferences).
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<KeyValueStore> create() async {
    try {
      return SharedPreferencesStore(await SharedPreferences.getInstance());
    } catch (_) {
      // بدون تخزين اللعبة بتضل شغّالة، بس ما بتحفظ.
      return InMemoryKeyValueStore();
    }
  }

  @override
  String? getString(String key) => _prefs.getString(key);
  @override
  bool? getBool(String key) => _prefs.getBool(key);
  @override
  double? getDouble(String key) => _prefs.getDouble(key);
  @override
  int? getInt(String key) => _prefs.getInt(key);
  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);
  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);
  @override
  Future<void> setDouble(String key, double value) => _prefs.setDouble(key, value);
  @override
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);
  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// تخزين بالذاكرة (للاختبارات، أو إذا التخزين الحقيقي مش متاح).
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _values = <String, Object>{};

  @override
  String? getString(String key) => _values[key] as String?;
  @override
  bool? getBool(String key) => _values[key] as bool?;
  @override
  double? getDouble(String key) => _values[key] as double?;
  @override
  int? getInt(String key) => _values[key] as int?;
  @override
  Future<void> setString(String key, String value) async => _values[key] = value;
  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;
  @override
  Future<void> setDouble(String key, double value) async => _values[key] = value;
  @override
  Future<void> setInt(String key, int value) async => _values[key] = value;
  @override
  Future<void> remove(String key) async => _values.remove(key);
}
