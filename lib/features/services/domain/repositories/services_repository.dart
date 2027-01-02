import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/service_catalogue.dart';

abstract interface class ServicesRepository {
  Future<Either<Failure, ServiceCatalogue>> getCatalogue({
    String query = '',
    ServiceCategory? category,
    List<ServiceCategory>? categories,
    bool fresh = false,
    Future<void>? cancelled,
  });
}
