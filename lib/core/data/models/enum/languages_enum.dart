import 'package:flutter/material.dart';

import '../../../utils/assets_generated/fonts.gen.dart';

enum LanguageEnum {
  english('en'),
  arabic('ar', isRtl: true);

  const LanguageEnum(this.code, {this.isRtl = false});
  final String code;
  final bool isRtl;
  Locale get asLocale => Locale(code);
  bool get isArabic => this == arabic;
  bool get isEnglish => this == english;
  LanguageEnum get opposite => isArabic ? english : arabic;
  String get translate => isArabic ? 'العربية' : 'English';
  // Poppins matches the audited Figma screens. No Arabic typography is provided
  // in that file, so retain the existing Arabic family/platform glyph fallback.
  String get fontFamily => switch (this) {
    english => FontFamily.poppins,
    arabic => FontFamily.nunito,
  };

  static LanguageEnum fromCode(String? code) =>
      values.where((language) => language.code == code).firstOrNull ?? english;
}
