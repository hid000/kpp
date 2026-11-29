import 'package:flutter/material.dart';

import '../storage/settings_storage.dart';
import 'vacancy_filter.dart';

/// Налаштування користувача, що переживають перезапуск застосунку.
class SettingsModel extends ChangeNotifier {
  SettingsModel(this._storage);

  static const String themeKey = 'theme_mode';
  static const String positionKey = 'desired_position';
  static const String sortKey = 'vacancy_sort';

  final SettingsStorage _storage;

  ThemeMode get themeMode => _storage.read(themeKey) == ThemeMode.dark.name
      ? ThemeMode.dark
      : ThemeMode.light;

  String get desiredPosition => _storage.read(positionKey) ?? '';

  VacancySort get vacancySort =>
      VacancySort.values.asNameMap()[_storage.read(sortKey)] ??
      VacancySort.newest;

  Future<void> setDarkTheme(bool dark) =>
      _write(themeKey, (dark ? ThemeMode.dark : ThemeMode.light).name);

  Future<void> setDesiredPosition(String value) =>
      _write(positionKey, value.trim());

  Future<void> setVacancySort(VacancySort sort) => _write(sortKey, sort.name);

  Future<void> _write(String key, String value) async {
    final Future<void> saved = _storage.write(key, value);
    notifyListeners();
    await saved;
  }
}
