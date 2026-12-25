import 'dart:async';
import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/service_catalogue.dart';
import '../../domain/repositories/services_repository.dart';

@injectable
class ServicesCubit extends RequestCubit<ServiceCatalogue> {
  ServicesCubit(this._repository);
  final ServicesRepository _repository;
  Timer? _timer;
  String _query = '';
  ServiceCategory? _category;
  List<ServiceCategory>? _categories;
  List<ServiceCategory> get categories => _categories ?? const [];
  ServiceCategory? get category => _category;

  void search(String input) {
    final next = input.trim();
    if (next == _query) return;
    _query = next;
    _change(debounce: next.isNotEmpty);
  }

  void select(ServiceCategory? value) {
    if (_category == value) return;
    _category = value;
    _change();
  }

  void clearFilters() {
    if (_query.isEmpty && _category == null) return;
    _query = '';
    _category = null;
    _change();
  }

  void _change({bool debounce = false}) {
    _timer?.cancel();
    reset(); // Invalidate any pending response before the debounce starts.
    if (debounce) {
      emit(const RequestState(status: RequestStatus.loading));
      _timer = Timer(const Duration(milliseconds: 350), _fetch);
    } else {
      unawaited(_fetch());
    }
  }

  Future<void> load({bool fresh = false}) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await _fetch(fresh: fresh);
  }

  Future<void> _fetch({bool fresh = false}) async {
    if (isClosed) return;
    await run(
      () => _repository.getCatalogue(
        query: _query,
        category: _category,
        categories: _categories,
        fresh: fresh,
      ),
    );
    if (isClosed || state.status != RequestStatus.success) return;
    _categories = state.data!.categories;
    if (_category != null && !categories.contains(_category)) select(null);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
