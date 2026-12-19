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
  // English follows Figma; Arabic follows the user-approved mutant_biometrics
  // Nunito configuration, including its bundled weights and glyph fallback.
  String get fontFamily => switch (this) {
    english => FontFamily.poppins,
    arabic => FontFamily.nunito,
  };

  static LanguageEnum fromCode(String? code) =>
      values.where((language) => language.code == code).firstOrNull ?? english;
}
