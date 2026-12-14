import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/news_catalogue.dart';
import '../../domain/repositories/news_repository.dart';

@injectable
class NewsCubit extends RequestCubit<NewsCatalogue> {
  NewsCubit(this._repository);
  final NewsRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(_repository.getCatalogue);
  }
}
