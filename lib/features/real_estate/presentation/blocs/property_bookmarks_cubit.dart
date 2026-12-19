import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/repositories/real_estate_repository.dart';

@injectable
class PropertyBookmarksCubit extends RequestCubit<Set<String>> {
  PropertyBookmarksCubit(this._repository);
  final PropertyBookmarksRepository _repository;
  Future<void> load() => run(_repository.getSaved);
  Future<void> toggle(String id) async {
    if (state.status == RequestStatus.loading || state.data == null) return;
    await run(() => _repository.setSaved(id, !state.data!.contains(id)));
  }
}
