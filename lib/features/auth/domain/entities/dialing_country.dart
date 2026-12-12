/// Initial dialing options. Replace/extend from the agreed country source.
enum DialingCountry {
  uae('AE', '🇦🇪', '+971'),
  saudiArabia('SA', '🇸🇦', '+966'),
  qatar('QA', '🇶🇦', '+974'),
  kuwait('KW', '🇰🇼', '+965'),
  bahrain('BH', '🇧🇭', '+973'),
  oman('OM', '🇴🇲', '+968'),
  india('IN', '🇮🇳', '+91'),
  unitedKingdom('GB', '🇬🇧', '+44'),
  unitedStates('US', '🇺🇸', '+1');

  const DialingCountry(this.isoCode, this.flag, this.callingCode);
  final String isoCode;
  final String flag;
  final String callingCode;
}
