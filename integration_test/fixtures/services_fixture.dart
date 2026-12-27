import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/services/domain/entities/service_catalogue.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/features/services/data/datasources/local/services_design_content.dart';
import 'package:one11_group/features/services/data/repositories/design_services_repository.dart';

class ServicesFixture implements ServicesRepository {
  ServiceCatalogue catalogue = ServicesDesignContent().read();
  Failure? failure;
  @override
  Future<Either<Failure, ServiceCatalogue>> getCatalogue({
    String query = '',
    ServiceCategory? category,
    List<ServiceCategory>? categories,
    bool fresh = false,
    Future<void>? cancelled,
  }) async => failure == null
      ? Right(DesignServicesRepository.filter(catalogue, query, category))
      : Left(failure!);
}
