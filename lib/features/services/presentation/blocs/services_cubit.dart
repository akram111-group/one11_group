import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/service_catalogue.dart';
import '../../domain/repositories/services_repository.dart';

@injectable
class ServicesCubit extends RequestCubit<ServiceCatalogue> {
  ServicesCubit(this._repository);
  final ServicesRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(_repository.getCatalogue);
  }
}
