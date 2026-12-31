import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_design_content.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_applicant_design_content.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_household_design_content.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

Future<void> main() async {
  await startFixtureApp();
  await WidgetsBinding.instance.endOfFrame;
  final applicant = CalculatorApplicantDetails(
    programme: CalculatorDesignContent().read().programmes.first,
    nationality: CalculatorApplicantDesignContent.read().nationalities.first,
    age: 38,
  );
  await getIt<AppRouter>().replaceAll([
    const HomeRoute(),
    CalculatorRoute(),
    CalculatorApplicantRoute(programme: applicant.programme),
    CalculatorHouseholdRoute(
      applicant: applicant,
      nationalities: CalculatorApplicantDesignContent.read().nationalities,
    ),
    CalculatorResultRoute(
      request: CalculatorEstimateRequest(
        applicant: applicant,
        household: CalculatorHouseholdDesignContent.read().initialDraft,
      ),
    ),
  ]);
}
