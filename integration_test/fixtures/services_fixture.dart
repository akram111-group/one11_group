import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/services/domain/entities/service_catalogue.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/features/services/data/datasources/local/services_design_content.dart';

class ServicesFixture implements ServicesRepository {
  ServiceCatalogue catalogue = ServicesDesignContent().read();
  Failure? failure;
  @override
  Future<Either<Failure, ServiceCatalogue>> getCatalogue() async =>
      failure == null ? Right(catalogue) : Left(failure!);
}
