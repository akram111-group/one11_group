import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';

import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/settings/presentation/screens/settings_screen.dart';

part 'app_router.gr.dart';

@lazySingleton
@AutoRouterConfig(replaceInRouteName: 'Screen,Route')
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: HomeRoute.page, initial: true),
    AutoRoute(page: SettingsRoute.page, path: '/settings'),
  ];
}
