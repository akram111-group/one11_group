import 'package:flutter/widgets.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/data/utils/flavor_settings.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/core/utils/font_licenses.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'safety_box_fixture.dart';
import 'services_fixture.dart';
import 'catalogue_design_fixtures.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';

/// Install in-memory authentication before the router/guards are constructed.
Future<SafetyBoxFixture> startFixtureApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  HydratedBloc.storage = MemoryBlocStorage();
  registerFontLicenses();
  await configureInjection(getFlavorSettings().environment);
  final fixture = await SafetyBoxFixture.install();
  await installCatalogueDesignFixtures();
  await getIt.unregister<ServicesRepository>();
  getIt.registerSingleton<ServicesRepository>(ServicesFixture());
  runApp(const App());
  return fixture;
}
