import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../injection.dart';

/// A session change disposes private requests and rendered customer data.
class ApplicationSession extends StatefulWidget {
  const ApplicationSession({required this.builder, super.key});
  final Widget Function(bool authenticated) builder;
  static final applicationCreated = ValueNotifier<int>(0);
  @override
  State<ApplicationSession> createState() => _ApplicationSessionState();
}

class _ApplicationSessionState extends State<ApplicationSession> {
  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    final auth = getIt<AuthCubit>();
    if (auth.state == AuthStatus.unknown) {
      try {
        await auth.restore();
      } on Exception {
        /* Keep customer data hidden if local session restoration fails. */
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthStatus>(
    bloc: getIt<AuthCubit>(),
    builder: (context, status) => KeyedSubtree(
      key: ValueKey('${status.name}-${getIt<AuthCubit>().revision}'),
      child: widget.builder(status == AuthStatus.authenticated),
    ),
  );
}
