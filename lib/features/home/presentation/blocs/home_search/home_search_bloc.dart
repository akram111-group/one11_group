import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../services/domain/entities/service_slug.dart';
import '../../../domain/entities/home_overview.dart';
import '../../../domain/repositories/home_repository.dart';

part 'home_search_event.dart';
part 'home_search_state.dart';

@injectable
class HomeSearchBloc extends Bloc<HomeSearchEvent, HomeSearchState> {
  HomeSearchBloc({required this.repository})
    : super(const HomeSearchInitial()) {
    on<HomeSearchQueryChanged>(_onQueryChanged);
    on<HomeSearchSubmitted>(_onSubmitted);
    on<HomeSearchRetryRequested>(_onRetryRequested);
    on<HomeSearchNextPageRequested>(_onNextPageRequested);
  }

  int _requestRevision = 0;
  final HomeRepository repository;
  Timer? _timer;
  Completer<void>? _cancellation;
  void _cancelRequest() {
    _cancellation?.complete();
    _cancellation = null;
  }

  String query = '';
  bool _fetching = false;
  bool _retryMore = false;

  void _onQueryChanged(
    HomeSearchQueryChanged event,
    Emitter<HomeSearchState> emit,
  ) {
    final value = event.value;

    final next = value.trim();
    if (next == query) return;
    query = next;
    _timer?.cancel();
    _cancelRequest();
    _fetching = false;
    _retryMore = false;
    ++_requestRevision;
    emit(const HomeSearchInitial());
    if (query.isEmpty) return;
    emit(const HomeSearchLoading());
    _timer = Timer(const Duration(milliseconds: 350), () {
      if (!isClosed) add(HomeSearchSubmitted());
    });
  }

  Future<void> _onSubmitted(
    HomeSearchSubmitted event,
    Emitter<HomeSearchState> emit,
  ) async {
    await _search(emit, more: false);
  }

  Future<void> _onRetryRequested(
    HomeSearchRetryRequested event,
    Emitter<HomeSearchState> emit,
  ) async {
    await _search(emit, more: _retryMore);
  }

  Future<void> _onNextPageRequested(
    HomeSearchNextPageRequested event,
    Emitter<HomeSearchState> emit,
  ) async {
    await _search(emit, more: true);
  }

  Future<void> _search(
    Emitter<HomeSearchState> emit, {
    required bool more,
  }) async {
    if (isClosed || query.isEmpty || _fetching) return;
    final previous = more ? state.data : null;
    if (more && (previous == null || !previous.hasMore)) return;
    final page = more ? previous!.page + 1 : 1;
    // A late tap on the old results must not cancel a new query's debounce.
    _timer?.cancel();
    _fetching = true;
    _retryMore = more;
    final cancellation = _cancellation = Completer<void>();
    final requestRevision = ++_requestRevision;
    emit(HomeSearchLoading(state.data));
    final result = await repository.searchServices(
      query,
      page: page,
      cancelled: cancellation.future,
    );
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    _cancellation = null;
    result.fold((failure) => emit(HomeSearchFailure(failure, state.data)), (
      value,
    ) {
      final unique = <int, HomeService>{
        if (previous != null)
          for (final service in previous.services) service.id: service,
        for (final service in value.services) service.id: service,
      };
      emit(
        HomeSearchSuccessful(
          HomeServicePage(
            services: ServiceSlug.distinct(unique.values, (s) => s.slug),
            page: value.page,
            hasMore: value.hasMore,
          ),
        ),
      );
    });
    _fetching = false;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    ++_requestRevision;
    _cancelRequest();
    return super.close();
  }
}
