import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

import '../../../../core/data/models/enum/languages_enum.dart';

part 'settings_input.freezed.dart';
part 'settings_input.gform.dart';

@freezed
@ReactiveFormAnnotation()
abstract class SettingsInput with _$SettingsInput {
  const factory SettingsInput({
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default(LanguageEnum.english)
    LanguageEnum language,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default(ThemeMode.light)
    ThemeMode themeMode,
  }) = _SettingsInput;
}
