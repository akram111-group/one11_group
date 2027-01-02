import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/failures.dart';
import '../../../domain/entities/paginated_result.dart';

part 'pagination_event.dart';
part 'pagination_state.dart';

class PaginationBloc<T> extends Bloc<PaginationEvent, PaginationState<T>> {
  PaginationBloc({required this.loadPage}) : super(PaginationState<T>()) {
    on<PaginationRetryRequested>(_onRetryRequested);
    on<PaginationRefreshRequested>(_onRefreshRequested);
    on<PaginationNextPageRequested>(_onNextPageRequested);
  }

  Future<void> _onRetryRequested(
    PaginationRetryRequested event,
    Emitter<PaginationState<T>> emit,
  ) => _retryRefresh ? _refresh(emit) : _loadMore(emit);

  Future<void> _onRefreshRequested(
    PaginationRefreshRequested event,
    Emitter<PaginationState<T>> emit,
  ) => _refresh(emit);

  Future<void> _onNextPageRequested(
    PaginationNextPageRequested event,
    Emitter<PaginationState<T>> emit,
  ) => _loadMore(emit);
  final Future<Either<Failure, PaginatedResult<T>>> Function(int page) loadPage;
  int _generation = 0;
  bool _retryRefresh = false;

  Future<void> _refresh(Emitter<PaginationState<T>> emit) async {
    final generation = ++_generation;
    final nextPage = state.nextPage;
    emit(
      PaginationState(items: state.items, nextPage: nextPage, loading: true),
    );
    await _load(emit, 1, generation, replace: true, failedNextPage: nextPage);
  }

  Future<void> _loadMore(Emitter<PaginationState<T>> emit) async {
    final page = state.nextPage;
    if (state.loading || page == null) return;
    emit(PaginationState(items: state.items, nextPage: page, loading: true));
    await _load(emit, page, _generation, replace: false, failedNextPage: page);
  }

  Future<void> _load(
    Emitter<PaginationState<T>> emit,
    int page,
    int generation, {
    required bool replace,
    required int? failedNextPage,
  }) async {
    final result = await loadPage(page);
    if (isClosed || generation != _generation) return;
    result.fold(
      (failure) {
        _retryRefresh = replace;
        emit(
          PaginationState(
            items: state.items,
            nextPage: failedNextPage,
            failure: failure,
          ),
        );
      },
      (data) {
        _retryRefresh = false;
        if (data.nextPage != null && data.nextPage! <= page) {
          throw StateError('The next pagination page must advance');
        }
        emit(
          PaginationState(
            items: [...(replace ? <T>[] : state.items), ...data.items],
            nextPage: data.nextPage,
          ),
        );
      },
    );
  }
}
