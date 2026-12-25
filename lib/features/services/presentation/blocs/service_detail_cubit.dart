import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/service_detail.dart';
import '../../domain/repositories/service_detail_repository.dart';

@injectable
class ServiceDetailCubit extends RequestCubit<ServiceDetail> {
  ServiceDetailCubit(this._repository);
  final ServiceDetailRepository _repository;
  Future<void> load(PublicService service) =>
      run(() => _repository.getDetail(service));
}
