part of 'settings_bloc.dart';

class SettingsState {
  const SettingsState({required this.language, required this.themeMode});
  final LanguageEnum language;
  final ThemeMode themeMode;
}

final class SettingsSaveFailure extends SettingsState {
  const SettingsSaveFailure(LanguageEnum language, ThemeMode themeMode)
    : super(language: language, themeMode: themeMode);
}
