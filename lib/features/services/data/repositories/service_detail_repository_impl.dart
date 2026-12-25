import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/service_detail.dart';
import '../../domain/repositories/service_detail_repository.dart';
import '../datasources/services_remote_datasource.dart';

@LazySingleton(as: ServiceDetailRepository)
class ServiceDetailRepositoryImpl extends BaseRepositoryImpl
    implements ServiceDetailRepository {
  ServiceDetailRepositoryImpl(this.remote);
  final ServicesRemoteDataSource remote;

  @override
  Future<Either<Failure, ServiceDetail>> getDetail(PublicService service) =>
      request(() async {
        final data = row(apiBody(await remote.detail(service.slug)));
        positiveId(data['id']);
        if (data['slug'] != null && data['slug'] != service.slug) {
          throw const FormatException('Unexpected service');
        }
        final detail = ServiceDetail(
          name: requiredText(plainText(data['name'])),
          intro: plainText(data['intro']),
          description: plainText(data['description']),
          steps: plainText(data['stepsProcedure']),
        );
        if (detail.intro.isEmpty &&
            detail.description.isEmpty &&
            detail.steps.isEmpty) {
          throw const FormatException('Missing service content');
        }
        return detail;
      });
}
