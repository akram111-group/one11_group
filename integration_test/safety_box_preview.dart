import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';

/// Manual simulator preview using in-memory authentication and PIN-status data.
/// Run this target explicitly; the production entry point never imports it.
Future<void> main() async {
  final fixture = await startFixtureApp();
  await fixture.signIn();
  await AccountDesignFixture.install(pinStatus: SafetyBoxPinStatus.notSet);
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([const HomeRoute()]);
}
