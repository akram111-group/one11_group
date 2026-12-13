import '../../../domain/entities/calculator_applicant.dart';

/// Figma reference values, not an eligibility catalogue or a user profile.
/// Replace through CalculatorRepository when the API is available.
abstract final class CalculatorApplicantDesignContent {
  static CalculatorApplicantOptions read() => CalculatorApplicantOptions(
    initialNationalityId: 'AE',
    nationalities: const [
      CalculatorNationality(
        'AE',
        'United Arab Emirates',
        'الإمارات العربية المتحدة',
      ),
      CalculatorNationality('SA', 'Saudi Arabia', 'المملكة العربية السعودية'),
      CalculatorNationality('QA', 'Qatar', 'قطر'),
      CalculatorNationality('KW', 'Kuwait', 'الكويت'),
      CalculatorNationality('BH', 'Bahrain', 'البحرين'),
      CalculatorNationality('OM', 'Oman', 'عُمان'),
      CalculatorNationality('IN', 'India', 'الهند'),
      CalculatorNationality('GB', 'United Kingdom', 'المملكة المتحدة'),
      CalculatorNationality('US', 'United States', 'الولايات المتحدة'),
    ],
  );
}
