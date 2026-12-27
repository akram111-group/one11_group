import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/models/enum/languages_enum.dart';
import '../../../../../core/data/utils/app_settings.dart';

part 'settings_event.dart';
part 'settings_state.dart';

/// Restores the existing app preferences synchronously before the first frame.
@lazySingleton
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({required this.settings})
    : super(
        SettingsState(
          language: settings.language,
          themeMode: settings.themeMode,
        ),
      ) {
    on<SettingsLanguageChanged>(_onLanguageChanged);
    on<SettingsThemeChanged>(_onThemeChanged);
  }

  final AppSettings settings;
  LanguageEnum get language => state.language;
  ThemeMode get themeMode => state.themeMode;

  Future<void> _onLanguageChanged(
    SettingsLanguageChanged event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settings.setLanguage(event.language);
      if (!isClosed && !emit.isDone) {
        emit(
          SettingsState(
            language: settings.language,
            themeMode: state.themeMode,
          ),
        );
      }
    } on Exception {
      if (!isClosed && !emit.isDone) {
        emit(SettingsSaveFailure(state.language, state.themeMode));
      }
    }
  }

  Future<void> _onThemeChanged(
    SettingsThemeChanged event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settings.setThemeMode(event.themeMode);
      if (!isClosed && !emit.isDone) {
        emit(
          SettingsState(
            language: state.language,
            themeMode: settings.themeMode,
          ),
        );
      }
    } on Exception {
      if (!isClosed && !emit.isDone) {
        emit(SettingsSaveFailure(state.language, state.themeMode));
      }
    }
  }

  @override
  @disposeMethod
  Future<void> close() => super.close();
}
