import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/features/visa/presentation/blocs/visa_selection/visa_selection_bloc.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

Future<void> main() async {
  await startFixtureApp();
  // The reference pair must be independent of any saved profile nationality.
  await getIt.unregister<VisaSelectionBloc>();
  getIt.registerFactory<VisaSelectionBloc>(
    () => VisaSelectionBloc(visaRepository: getIt<VisaRepository>()),
  );
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([const HomeRoute(), VisaRoute()]);
}
