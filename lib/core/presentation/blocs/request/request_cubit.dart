import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/failures.dart';

enum RequestStatus { initial, loading, success, failure }

class RequestState<T> {
  const RequestState({
    this.status = RequestStatus.initial,
    this.data,
    this.failure,
  });
  final RequestStatus status;
  final T? data;
  final Failure? failure;
}

/// Latest request wins; disposed screens never receive late results.
class RequestCubit<T> extends Cubit<RequestState<T>> {
  RequestCubit() : super(RequestState<T>());
  int _requestId = 0;

  Future<void> run(Future<Either<Failure, T>> Function() request) async {
    final id = ++_requestId;
    emit(RequestState(status: RequestStatus.loading, data: state.data));
    final result = await request();
    if (isClosed || id != _requestId) return;
    result.fold(
      (failure) => emit(
        RequestState(
          status: RequestStatus.failure,
          data: state.data,
          failure: failure,
        ),
      ),
      (data) => emit(RequestState(status: RequestStatus.success, data: data)),
    );
  }

  void reset() {
    ++_requestId;
    emit(RequestState<T>());
  }
}
