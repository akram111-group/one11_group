import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/failures.dart';
import '../../../domain/entities/paginated_result.dart';

class PaginationState<T> {
  PaginationState({
    List<T> items = const [],
    this.nextPage = 1,
    this.loading = false,
    this.failure,
  }) : items = List.unmodifiable(items);
  final List<T> items;
  final int? nextPage;
  final bool loading;
  final Failure? failure;
}

class PaginationCubit<T> extends Cubit<PaginationState<T>> {
  PaginationCubit(this._loadPage) : super(PaginationState<T>());
  final Future<Either<Failure, PaginatedResult<T>>> Function(int page)
  _loadPage;
  int _generation = 0;
  bool _retryRefresh = false;

  Future<void> retry() => _retryRefresh ? refresh() : loadMore();

  Future<void> refresh() async {
    final generation = ++_generation;
    final nextPage = state.nextPage;
    emit(
      PaginationState(items: state.items, nextPage: nextPage, loading: true),
    );
    await _load(1, generation, replace: true, failedNextPage: nextPage);
  }

  Future<void> loadMore() async {
    final page = state.nextPage;
    if (state.loading || page == null) return;
    emit(PaginationState(items: state.items, nextPage: page, loading: true));
    await _load(page, _generation, replace: false, failedNextPage: page);
  }

  Future<void> _load(
    int page,
    int generation, {
    required bool replace,
    required int? failedNextPage,
  }) async {
    final result = await _loadPage(page);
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
