import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';

/// Recreate the invoice Bloc when the account or filter changes.
class PaymentSession extends StatelessWidget {
  const PaymentSession({
    required this.requestKey,
    required this.builder,
    super.key,
  });
  final Object? requestKey;
  final Widget Function(BuildContext context, bool authenticated) builder;
  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, status) => KeyedSubtree(
      key: ValueKey('${status.name}-${getIt<AuthBloc>().revision}-$requestKey'),
      child: builder(context, status == AuthStatus.authenticated),
    ),
  );
}

class PaymentGuest extends StatefulWidget {
  const PaymentGuest({super.key});
  @override
  State<PaymentGuest> createState() => _PaymentGuestState();
}

class _PaymentGuestState extends State<PaymentGuest> {
  bool _opening = false;
  Future<void> _signIn() async {
    if (_opening) return;
    _opening = true;
    final router = getIt<AppRouter>();
    try {
      await router.push(SignInRoute(onAuthenticated: () => router.maybePop()));
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => BaseEmptyWidget(
    message: context.l10n.payments_sign_in,
    action: TextButton(
      onPressed: _signIn,
      child: Text(context.l10n.appointments_sign_in_action),
    ),
  );
}
