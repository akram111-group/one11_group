part of 'settings_bloc.dart';

sealed class SettingsEvent {
  const SettingsEvent();
}

final class SettingsLanguageChanged extends SettingsEvent {
  const SettingsLanguageChanged(this.language);
  final LanguageEnum language;
}

final class SettingsThemeChanged extends SettingsEvent {
  const SettingsThemeChanged(this.themeMode);
  final ThemeMode themeMode;
}
