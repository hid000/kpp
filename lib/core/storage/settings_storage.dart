import 'package:shared_preferences/shared_preferences.dart';

/// Сховище налаштувань «ключ — значення».
abstract interface class SettingsStorage {
  String? read(String key);
  Future<void> write(String key, String value);
}

/// Постійне збереження на пристрої (у Web — localStorage браузера).
class SharedPrefsStorage implements SettingsStorage {
  const SharedPrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
}

/// Для тестів: значення живуть лише в пам'яті.
class InMemoryStorage implements SettingsStorage {
  final Map<String, String> values = {};

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}
