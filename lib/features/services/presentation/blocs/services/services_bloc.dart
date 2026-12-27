import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../data/service_list_cache.dart';
import '../../../domain/entities/service_catalogue.dart';
import '../../../domain/repositories/services_repository.dart';

part 'services_event.dart';
part 'services_state.dart';

@injectable
class ServicesBloc extends HydratedBloc<ServicesEvent, ServicesState> {
  ServicesBloc({required this.servicesRepository})
    : super(const ServicesInitial(), storage: catalogueStorage()) {
    _categories = state.data?.categories;
    on<ServicesQueryChanged>(_onQueryChanged);
    on<ServicesCategorySelected>(_onCategorySelected);
    on<ServicesFiltersCleared>(_onFiltersCleared);
    on<ServicesRequested>(_onRequested);
    on<ServicesRetryRequested>(_onRetryRequested);
  }

  ServiceListCache<ServiceCatalogue>? get _cache {
    final repository = servicesRepository;
    return repository is ServiceListCache<ServiceCatalogue>
        ? repository as ServiceListCache<ServiceCatalogue>
        : null;
  }

  @override
  String get storagePrefix => 'services.public.v1.';
  @override
  String get id => _cache?.cacheNamespace ?? '';

  @override
  ServicesState? fromJson(Map<String, dynamic> json) {
    final data = restoreServiceList(_cache, json);
    return data == null ? null : ServicesSuccessful(data);
  }

  @override
  Map<String, dynamic>? toJson(ServicesState state) =>
      state is ServicesSuccessful ? _cache?.publicSnapshot(state.data!) : null;

  int _requestRevision = 0;
  final ServicesRepository servicesRepository;
  Timer? _timer;
  Completer<void>? _cancellation;
  void _cancelRequest() {
    _cancellation?.complete();
    _cancellation = null;
  }

  String _query = '';
  ServiceCategory? _category;
  List<ServiceCategory>? _categories;
  List<ServiceCategory> get categories => _categories ?? const [];
  ServiceCategory? get category => _category;

  Future<void> _onQueryChanged(
    ServicesQueryChanged event,
    Emitter<ServicesState> emit,
  ) async {
    final input = event.input;

    final next = input.trim();
    if (next == _query) return;
    _query = next;
    await _change(emit, debounce: next.isNotEmpty);
  }

  Future<void> _onCategorySelected(
    ServicesCategorySelected event,
    Emitter<ServicesState> emit,
  ) async {
    final value = event.value;

    if (_category == value) return;
    _category = value;
    await _change(emit);
  }

  Future<void> _onFiltersCleared(
    ServicesFiltersCleared event,
    Emitter<ServicesState> emit,
  ) async {
    if (_query.isEmpty && _category == null) return;
    _query = '';
    _category = null;
    await _change(emit);
  }

  Future<void> _change(
    Emitter<ServicesState> emit, {
    bool debounce = false,
  }) async {
    _timer?.cancel();
    _cancelRequest();
    ++_requestRevision;
    emit(
      const ServicesInitial(),
    ); // Invalidate any pending response before the debounce starts.
    if (debounce) {
      emit(const ServicesLoading());
      _timer = Timer(const Duration(milliseconds: 350), () {
        if (!isClosed) add(ServicesRetryRequested());
      });
    } else {
      await _fetch(emit);
    }
  }

  Future<void> _onRequested(
    ServicesRequested event,
    Emitter<ServicesState> emit,
  ) async {
    final fresh = event.fresh;

    if (isClosed || state is ServicesLoading) return;
    await _fetch(emit, fresh: fresh);
  }

  Future<void> _fetch(Emitter<ServicesState> emit, {bool fresh = false}) async {
    if (isClosed) return;
    _cancelRequest();
    final cancellation = _cancellation = Completer<void>();
    final requestRevision = ++_requestRevision;
    emit(ServicesLoading(state.data));
    final result = await servicesRepository.getCatalogue(
      query: _query,
      category: _category,
      categories: _query.isEmpty && _category == null ? null : _categories,
      fresh: fresh,
      cancelled: cancellation.future,
    );
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    _cancellation = null;
    result.fold(
      (failure) => emit(ServicesFailure(failure, state.data)),
      (data) => emit(ServicesSuccessful(data)),
    );
    if (isClosed || state is! ServicesSuccessful) return;
    _categories = state.data!.categories;
    if (_category != null && !categories.contains(_category)) {
      add(ServicesCategorySelected(null));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    ++_requestRevision;
    _cancelRequest();
    return super.close();
  }

  Future<void> _onRetryRequested(
    ServicesRetryRequested event,
    Emitter<ServicesState> emit,
  ) => _fetch(emit);
}
