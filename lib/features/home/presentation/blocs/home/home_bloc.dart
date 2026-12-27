import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../../services/data/service_list_cache.dart';
import '../../../domain/entities/home_overview.dart';
import '../../../domain/repositories/home_repository.dart';

part 'home_event.dart';
part 'home_state.dart';

@injectable
class HomeBloc extends HydratedBloc<HomeEvent, HomeState> {
  HomeBloc({required this.homeRepository})
    : super(const HomeInitial(), storage: catalogueStorage()) {
    on<HomeRequested>(_onRequested);
    on<HomeReset>(_onReset);
  }

  ServiceListCache<HomeOverview>? get _cache {
    final repository = homeRepository;
    return repository is ServiceListCache<HomeOverview>
        ? repository as ServiceListCache<HomeOverview>
        : null;
  }

  @override
  String get storagePrefix => 'home.public.v1.';
  @override
  String get id => _cache?.cacheNamespace ?? '';

  @override
  HomeState? fromJson(Map<String, dynamic> json) {
    final data = restoreServiceList(_cache, json);
    return data == null ? null : HomeSuccessful(data);
  }

  @override
  Map<String, dynamic>? toJson(HomeState state) =>
      state is HomeSuccessful ? _cache?.publicSnapshot(state.data!) : null;

  int _requestRevision = 0;
  bool get requestStarted => _requestRevision > 0;
  final HomeRepository homeRepository;

  Future<void> _onRequested(
    HomeRequested event,
    Emitter<HomeState> emit,
  ) async {
    final fresh = event.fresh;

    if (isClosed || state is HomeLoading) return;
    final requestRevision = ++_requestRevision;
    emit(HomeLoading(state.data));
    final result = await homeRepository.getOverview(fresh: fresh);
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(HomeFailure(failure, state.data)),
      (data) => emit(HomeSuccessful(data)),
    );
  }

  void _onReset(HomeReset event, Emitter<HomeState> emit) {
    ++_requestRevision;
    emit(const HomeInitial());
  }
}
