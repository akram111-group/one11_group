import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/request/request_cubit.dart';
import 'base_error_widget.dart';

class RequestBuilder<T> extends StatelessWidget {
  const RequestBuilder({
    super.key,
    required this.cubit,
    required this.builder,
    this.onRetry,
    this.loading,
    this.retainData = false,
  });
  final RequestCubit<T> cubit;
  final Widget Function(BuildContext, T?) builder;
  final VoidCallback? onRetry;
  final Widget? loading;

  /// Keeps loaded content mounted during refresh and a recoverable refresh error.
  /// The caller should surface refresh failures without replacing that content.
  final bool retainData;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RequestCubit<T>, RequestState<T>>(
        bloc: cubit,
        builder: (context, state) {
          if (retainData && state.data != null) {
            return builder(context, state.data);
          }
          return switch (state.status) {
            RequestStatus.initial => const SizedBox.shrink(),
            RequestStatus.loading =>
              loading ??
                  const Center(child: CircularProgressIndicator.adaptive()),
            RequestStatus.failure => BaseErrorWidget(
              failure: state.failure,
              onRetry: onRetry,
            ),
            RequestStatus.success => builder(context, state.data),
          };
        },
      );
}
