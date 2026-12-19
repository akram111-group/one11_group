import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/service_catalogue.dart';
import '../../domain/repositories/services_repository.dart';
import '../datasources/local/services_design_content.dart';

@LazySingleton(as: ServicesRepository)
class DesignServicesRepository implements ServicesRepository {
  DesignServicesRepository(this._content);
  final ServicesDesignContent _content;
  @override
  Future<Either<Failure, ServiceCatalogue>> getCatalogue() async =>
      Right(_content.read());
}
