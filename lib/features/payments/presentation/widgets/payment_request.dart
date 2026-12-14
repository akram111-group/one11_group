import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';

/// Each session owns its requests. Sign out disposes data and late responses.
class PaymentRequest<T> extends StatelessWidget {
  const PaymentRequest({
    required this.load,
    required this.requestKey,
    required this.builder,
    super.key,
  });
  final Object? requestKey;
  final Future<Either<Failure, T>> Function() load;
  final Widget Function(
    BuildContext context,
    RequestState<T> state,
    bool authenticated,
  )
  builder;
  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthStatus>(
    bloc: getIt<AuthCubit>(),
    builder: (context, status) => BlocProvider(
      key: ValueKey(
        '${status.name}-${getIt<AuthCubit>().revision}-$requestKey',
      ),
      create: (_) {
        final cubit = RequestCubit<T>();
        if (status == AuthStatus.authenticated) cubit.run(load);
        return cubit;
      },
      child: BlocConsumer<RequestCubit<T>, RequestState<T>>(
        listenWhen: (previous, current) =>
            current.status == RequestStatus.failure && current.data != null,
        listener: (context, state) => getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        ),
        builder: (context, state) =>
            builder(context, state, status == AuthStatus.authenticated),
      ),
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
