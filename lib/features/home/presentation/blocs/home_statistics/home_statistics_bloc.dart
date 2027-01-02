import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../../cms/domain/public_cms_repository.dart';

part 'home_statistics_event.dart';
part 'home_statistics_state.dart';

@injectable
class HomeStatisticsBloc
    extends HydratedBloc<HomeStatisticsEvent, HomeStatisticsState> {
  HomeStatisticsBloc({required this.repository, required this.configuration})
    : super(const HomeStatisticsInitial(), storage: catalogueStorage()) {
    on<HomeStatisticsRequested>(_onRequested);
  }
  final PublicCmsRepository repository;
  final Configuration configuration;
  @override
  String get storagePrefix => 'home.statistics.v1.';
  @override
  String get id => configuration.baseUrl;

  @override
  HomeStatisticsState? fromJson(Map<String, dynamic> json) {
    final saved = json['saved'], items = json['items'];
    if (saved is! int || items is! List || items.length > 50) return null;
    final age = DateTime.now().millisecondsSinceEpoch - saved;
    if (age < 0 || age > const Duration(days: 1).inMilliseconds) return null;
    final stats = <HomeStatistic>[];
    for (final item in items) {
      if (item case {'label': String label, 'value': String value}) {
        stats.add((label: label, value: value));
      } else {
        return null;
      }
    }
    return HomeStatisticsSuccessful(List.unmodifiable(stats), saved);
  }

  @override
  Map<String, dynamic>? toJson(HomeStatisticsState state) =>
      state is HomeStatisticsSuccessful
      ? {
          'saved': state.saved,
          'items': [
            for (final item in state.items)
              {'label': item.label, 'value': item.value},
          ],
        }
      : null;

  Future<void> _onRequested(
    HomeStatisticsRequested event,
    Emitter<HomeStatisticsState> emit,
  ) async {
    if (state is HomeStatisticsLoading) return;
    emit(HomeStatisticsLoading(state.items));
    final result = await repository.statistics();
    if (emit.isDone) return;
    result.fold(
      (_) => emit(HomeStatisticsFailure(state.items)),
      (items) => emit(
        HomeStatisticsSuccessful(items, DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }
}
