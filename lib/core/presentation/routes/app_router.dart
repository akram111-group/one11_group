import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/settings/presentation/screens/settings_screen.dart';
import '../../../features/welcome/presentation/screens/welcome_screen.dart';
import '../../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../../features/auth/presentation/screens/create_account_screen.dart';
import '../../../features/auth/presentation/screens/uae_pass_sign_up_screen.dart';
import '../../../features/auth/presentation/auth_destination.dart';
import '../../../features/auth/domain/entities/registration_result.dart';

part 'app_router.gr.dart';

@lazySingleton
@AutoRouterConfig(replaceInRouteName: 'Screen,Route')
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: WelcomeRoute.page, initial: true),
    AutoRoute(page: SignInRoute.page, path: '/sign-in'),
    AutoRoute(page: CreateAccountRoute.page, path: '/create-account'),
    AutoRoute(page: UaePassSignUpRoute.page, path: '/sign-up/uae-pass'),
    AutoRoute(page: HomeRoute.page, path: '/home'),
    AutoRoute(page: SettingsRoute.page, path: '/settings'),
  ];
}
