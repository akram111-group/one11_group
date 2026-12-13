import 'package:flutter/widgets.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'package:one11_group/features/community/presentation/widgets/community_sheet.dart';
import 'fixtures/community_fixture.dart';

/// Explicit Figma preview. Membership updates remain in memory only.
Future<void> main() async {
  final session = await startFixtureApp();
  await session.signIn();
  await CommunityFixture.install();
  await WidgetsBinding.instance.endOfFrame;
  final router = getIt<AppRouter>();
  await router.replaceAll([const HomeRoute()]);
  await WidgetsBinding.instance.endOfFrame;
  final context = router.navigatorKey.currentContext;
  if (context != null && context.mounted) {
    await CommunitySheet.show(context);
  }
}
