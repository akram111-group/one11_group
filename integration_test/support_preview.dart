import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/support_fixture.dart';

/// Explicit sample tickets and in-memory creation; no real enquiry is sent.
Future<void> main() async {
  final session = await startFixtureApp();
  await session.signIn();
  await SupportFixture.install();
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([
    const HomeRoute(),
    const SupportRoute(),
  ]);
}
