import 'package:injectable/injectable.dart';
import '../../../domain/entities/visa_selection.dart';

/// Bundled Figma defaults and a reference selector catalogue, not entry rules.
/// Replace the VisaRepository implementation when the catalogue API is supplied.
@lazySingleton
class VisaDesignContent {
  VisaOptions read() => VisaOptions(
    passports: _countries,
    destinations: _countries,
    residencyPermits: _countries,
    initialPassportId: 'AE',
    initialDestinationId: 'AO',
  );
  static const _countries = [
    VisaCountry(
      id: 'AE',
      name: 'United Arab Emirates',
      arabicName: 'الإمارات العربية المتحدة',
      flag: '🇦🇪',
    ),
    VisaCountry(id: 'AO', name: 'Angola', arabicName: 'أنغولا', flag: '🇦🇴'),
    VisaCountry(
      id: 'SA',
      name: 'Saudi Arabia',
      arabicName: 'المملكة العربية السعودية',
      flag: '🇸🇦',
    ),
    VisaCountry(id: 'QA', name: 'Qatar', arabicName: 'قطر', flag: '🇶🇦'),
    VisaCountry(id: 'KW', name: 'Kuwait', arabicName: 'الكويت', flag: '🇰🇼'),
    VisaCountry(id: 'BH', name: 'Bahrain', arabicName: 'البحرين', flag: '🇧🇭'),
    VisaCountry(id: 'OM', name: 'Oman', arabicName: 'عُمان', flag: '🇴🇲'),
    VisaCountry(id: 'IN', name: 'India', arabicName: 'الهند', flag: '🇮🇳'),
    VisaCountry(
      id: 'GB',
      name: 'United Kingdom',
      arabicName: 'المملكة المتحدة',
      flag: '🇬🇧',
    ),
    VisaCountry(
      id: 'US',
      name: 'United States',
      arabicName: 'الولايات المتحدة',
      flag: '🇺🇸',
    ),
  ];
}
