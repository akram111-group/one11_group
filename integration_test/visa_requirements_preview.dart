import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/visa/data/datasources/local/visa_design_content.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/features/visa/data/datasources/local/visa_requirements_design_content.dart';
import 'package:one11_group/features/visa/domain/entities/visa_requirements.dart';
import 'fixtures/fixture_app.dart';

Future<void> main() async {
  await startFixtureApp();
  await WidgetsBinding.instance.endOfFrame;
  final options = VisaDesignContent().read();
  final request = VisaCheckRequest(
    passport: options.passports.firstWhere((c) => c.id == 'AE'),
    destination: options.destinations.firstWhere((c) => c.id == 'AO'),
  );
  await getIt<AppRouter>().replaceAll([
    const HomeRoute(),
    VisaRoute(),
    VisaRequirementsRoute(
      request: request,
      requirements:
          VisaRequirementsDesignContent.read(request) as VisaRequirements,
    ),
  ]);
}
