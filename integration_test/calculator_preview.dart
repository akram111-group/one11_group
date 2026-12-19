import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

/// Bundled Figma catalogue only; no live pricing or calculation is requested.
Future<void> main() async {
  await startFixtureApp();
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([const HomeRoute(), CalculatorRoute()]);
}
