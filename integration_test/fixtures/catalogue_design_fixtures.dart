import 'package:one11_group/injection.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/features/visa/data/repositories/design_visa_repository.dart';
import 'package:one11_group/features/visa/data/datasources/local/visa_design_content.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/calculator/data/repositories/design_calculator_repository.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_design_content.dart';
import 'package:one11_group/features/citizenship/domain/repositories/citizenship_repository.dart';
import 'package:one11_group/features/citizenship/data/repositories/design_citizenship_repository.dart';
import 'package:one11_group/features/citizenship/data/datasources/local/citizenship_design_content.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/real_estate/data/repositories/design_real_estate_repository.dart';
import 'package:one11_group/features/real_estate/data/datasources/local/real_estate_design_content.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/applications/data/repositories/design_applications_repository.dart';

Future<void> installCatalogueDesignFixtures() async {
  await getIt.unregister<VisaRepository>();
  getIt.registerSingleton<VisaRepository>(
    DesignVisaRepository(VisaDesignContent()),
  );
  await getIt.unregister<CalculatorRepository>();
  getIt.registerSingleton<CalculatorRepository>(
    DesignCalculatorRepository(CalculatorDesignContent()),
  );
  await getIt.unregister<CitizenshipRepository>();
  getIt.registerSingleton<CitizenshipRepository>(
    DesignCitizenshipRepository(CitizenshipDesignContent()),
  );
  await getIt.unregister<RealEstateRepository>();
  getIt.registerSingleton<RealEstateRepository>(
    DesignRealEstateRepository(RealEstateDesignContent()),
  );
  await getIt.unregister<ApplicationsRepository>();
  getIt.registerSingleton<ApplicationsRepository>(
    DesignApplicationsRepository(),
  );
}
