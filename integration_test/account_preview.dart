import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

/// Explicit test-only target. No sample identity is used by lib/main.dart.
Future<void> main() async {
  final session = await startFixtureApp();
  await session.signIn();
  await AccountDesignFixture.install();
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([
    const HomeRoute(children: [AccountRoute()]),
  ]);
}
