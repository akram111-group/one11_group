/// Initial dialing options. Replace/extend from the agreed country source.
enum DialingCountry {
  uae('AE', '🇦🇪', '+971', 'United Arab Emirates', 'الإمارات العربية المتحدة'),
  saudiArabia('SA', '🇸🇦', '+966', 'Saudi Arabia', 'المملكة العربية السعودية'),
  qatar('QA', '🇶🇦', '+974', 'Qatar', 'قطر'),
  kuwait('KW', '🇰🇼', '+965', 'Kuwait', 'الكويت'),
  bahrain('BH', '🇧🇭', '+973', 'Bahrain', 'البحرين'),
  oman('OM', '🇴🇲', '+968', 'Oman', 'عمان'),
  india('IN', '🇮🇳', '+91', 'India', 'الهند'),
  unitedKingdom('GB', '🇬🇧', '+44', 'United Kingdom', 'المملكة المتحدة'),
  unitedStates('US', '🇺🇸', '+1', 'United States', 'الولايات المتحدة');

  const DialingCountry(
    this.isoCode,
    this.flag,
    this.callingCode,
    this.englishName,
    this.arabicName,
  );
  final String isoCode, flag, callingCode, englishName, arabicName;
  String label(bool arabic) =>
      '${arabic ? arabicName : englishName} ($callingCode)';
  Iterable<String> get searchTerms => [
    isoCode,
    callingCode,
    englishName,
    arabicName,
  ];
}
