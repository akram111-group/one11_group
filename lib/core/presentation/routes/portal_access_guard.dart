import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:flutter/widgets.dart';
import '../../domain/entities/failures.dart';
import '../../domain/repositories/portal_access_repository.dart';
import '../../utils/ext/failure_ext.dart';
import 'app_router.dart';
import 'navigation_service.dart';

@lazySingleton
class PortalAccessGuard extends AutoRouteGuard {
  PortalAccessGuard(this.access, this.navigation);
  final PortalAccessRepository access;
  final NavigationService navigation;
  // AutoTabsRouter switches mounted tabs without invoking route guards.
  Future<void> openTab(BuildContext context, VoidCallback onAllowed) async {
    Future<void> check({bool maySignIn = true}) async {
      final result = await access.check(PortalFeature.calendar);
      if (!context.mounted) return;
      await result.fold((failure) async {
        if (maySignIn &&
            failure is ServerFailure &&
            failure.errorCode == ServerErrorCode.unauthenticated) {
          await context.router.root.push(
            SignInRoute(
              onAuthenticated: () async {
                await context.router.root.maybePop();
                if (context.mounted) await check(maySignIn: false);
              },
            ),
          );
        } else {
          navigation.showMessage(failure.localizedMessage(context));
        }
      }, (_) async => onAllowed());
    }

    await check();
  }

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) async {
    final feature = resolver.route.name == AppointmentsRoute.name
        ? PortalFeature.calendar
        : PortalFeature.support;
    Future<void> finish() async {
      final result = await access.check(feature);
      if (resolver.isResolved) return;
      result.fold((failure) {
        final context = router.root.navigatorKey.currentContext;
        if (context != null) {
          navigation.showMessage(failure.localizedMessage(context));
        }
        resolver.next(false);
      }, (_) => resolver.next(true));
    }

    final result = await access.check(feature);
    if (resolver.isResolved) return;
    final needsLogin = result.fold(
      (f) =>
          f is ServerFailure && f.errorCode == ServerErrorCode.unauthenticated,
      (_) => false,
    );
    if (needsLogin) {
      await resolver.redirect(SignInRoute(onAuthenticated: finish));
      if (!resolver.isResolved) resolver.next(false);
      return;
    }
    result.fold((failure) {
      final context = router.root.navigatorKey.currentContext;
      if (context != null) {
        navigation.showMessage(failure.localizedMessage(context));
      }
      resolver.next(false);
    }, (_) => resolver.next(true));
  }
}
