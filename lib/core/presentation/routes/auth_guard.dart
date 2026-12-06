import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';

import '../blocs/auth/auth_cubit.dart';

/// Attach to protected routes; the auth feature supplies its login redirect UI.
@lazySingleton
class AuthGuard extends AutoRouteGuard {
  AuthGuard(this._auth);
  final AuthCubit _auth;

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) async {
    try {
      await _auth.restore();
      resolver.next(_auth.state == AuthStatus.authenticated);
    } on Exception {
      resolver.next(false);
    }
  }
}
