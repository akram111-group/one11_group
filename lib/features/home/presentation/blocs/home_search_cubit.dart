import 'dart:async';
import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/home_overview.dart';
import '../../../services/domain/entities/service_slug.dart';
import '../../domain/repositories/home_repository.dart';

@injectable
class HomeSearchCubit extends RequestCubit<HomeServicePage> {
  HomeSearchCubit(this.repository);
  final HomeRepository repository;
  Timer? _timer;
  String query = '';
  int _revision = 0;
  int? _pendingPage;
  bool _retryMore = false;

  void changeQuery(String value) {
    final next = value.trim();
    if (next == query) return;
    query = next;
    ++_revision;
    _timer?.cancel();
    _pendingPage = null;
    _retryMore = false;
    reset();
    if (query.isEmpty) return;
    emit(const RequestState(status: RequestStatus.loading));
    _timer = Timer(const Duration(milliseconds: 350), searchNow);
  }

  Future<void> searchNow() => _search(more: false);
  Future<void> retry() => _search(more: _retryMore);
  Future<void> loadMore() => _search(more: true);

  Future<void> _search({required bool more}) async {
    _timer?.cancel();
    if (isClosed || query.isEmpty) return;
    final previous = more ? state.data : null;
    if (more && (previous == null || !previous.hasMore)) return;
    final page = more ? previous!.page + 1 : 1;
    if (_pendingPage == page) return;
    final revision = _revision;
    _pendingPage = page;
    _retryMore = more;
    final currentQuery = query;
    await run(() async {
      final result = await repository.searchServices(currentQuery, page: page);
      return result.map((value) {
        final unique = <int, HomeService>{
          for (final service in [...?previous?.services, ...value.services])
            service.id: service,
        };
        return HomeServicePage(
          services: ServiceSlug.distinct(unique.values, (s) => s.slug),
          page: value.page,
          hasMore: value.hasMore,
        );
      });
    });
    if (revision == _revision) _pendingPage = null;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
