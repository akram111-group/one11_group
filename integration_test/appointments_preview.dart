import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/appointments_fixture.dart';

Future<void> main() async {
  final fixture = await startFixtureApp();
  await fixture.signIn();
  await installDesignAppointments();
  await WidgetsBinding.instance.endOfFrame;
  getIt<AppRouter>().replaceAll([
    const HomeRoute(children: [AppointmentsRoute()]),
  ]);
}
