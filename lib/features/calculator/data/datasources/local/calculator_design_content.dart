import 'package:injectable/injectable.dart';
import '../../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../domain/entities/calculator_programme.dart';

/// Figma reference catalogue while the backend contract is pending, like Home.
/// Amounts are source design content, not verified live prices or quote rules.
@lazySingleton
class CalculatorDesignContent {
  CalculatorCatalogue read() => CalculatorCatalogue(
    initialProgrammeId: 'st-kitts-nevis',
    programmes: [
      CalculatorProgramme(
        id: 'st-kitts-nevis',
        name: 'St Kitts & Nevis',
        arabicName: 'سانت كيتس ونيفيس',
        category: CalculatorProgrammeCategory.citizenship,
        minimumInvestment: 250000,
        currency: 'USD',
        image: Uri(
          scheme: 'asset',
          path: Assets.icons.png.welcome.citizenship.path,
        ),
      ),
      CalculatorProgramme(
        id: 'antigua-barbuda',
        name: 'Antigua & Barbuda',
        arabicName: 'أنتيغوا وبربودا',
        category: CalculatorProgrammeCategory.citizenship,
        minimumInvestment: 230000,
        currency: 'USD',
        image: Uri(
          scheme: 'asset',
          path: Assets.icons.png.welcome.residency.path,
        ),
      ),
      CalculatorProgramme(
        id: 'turkiye',
        name: 'Türkiye',
        arabicName: 'تركيا',
        category: CalculatorProgrammeCategory.citizenship,
        minimumInvestment: 400000,
        currency: 'USD',
        image: Uri(
          scheme: 'asset',
          path: Assets.icons.png.welcome.advisory.path,
        ),
      ),
      CalculatorProgramme(
        id: 'portugal',
        name: 'Portugal',
        arabicName: 'البرتغال',
        category: CalculatorProgrammeCategory.goldenVisa,
        minimumInvestment: 500000,
        currency: 'USD',
        image: Uri(
          scheme: 'asset',
          path: Assets.icons.png.welcome.realEstate.path,
        ),
      ),
    ],
  );
}
