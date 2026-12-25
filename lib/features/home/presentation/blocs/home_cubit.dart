import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/home_overview.dart';
import '../../domain/repositories/home_repository.dart';

@injectable
class HomeCubit extends RequestCubit<HomeOverview> {
  HomeCubit(this._repository);
  final HomeRepository _repository;
  Future<void> load({bool fresh = false}) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.getOverview(fresh: fresh));
  }
}
