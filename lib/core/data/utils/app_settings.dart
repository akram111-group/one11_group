import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/enum/languages_enum.dart';

/// Shared presentation preferences, restored before the first frame.
@lazySingleton
class AppSettings extends ChangeNotifier {
  AppSettings(this._preferences)
    : _language = LanguageEnum.fromCode(_preferences.getString(_languageKey)),
      _themeMode = ThemeMode.values.firstWhere(
        (mode) => mode.name == _preferences.getString(_themeKey),
        orElse: () => ThemeMode.light,
      );

  static const _languageKey = 'app_language';
  static const _themeKey = 'app_theme_mode';
  final SharedPreferences _preferences;
  LanguageEnum _language;
  ThemeMode _themeMode;

  LanguageEnum get language => _language;
  ThemeMode get themeMode => _themeMode;

  Future<void> setLanguage(LanguageEnum language) async {
    if (!await _preferences.setString(_languageKey, language.code)) {
      throw Exception('Could not save language preference');
    }
    _language = language;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (!await _preferences.setString(_themeKey, mode.name)) {
      throw Exception('Could not save theme preference');
    }
    _themeMode = mode;
    notifyListeners();
  }

  @disposeMethod
  void close() => dispose();
}
