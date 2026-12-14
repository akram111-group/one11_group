import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/service_catalogue.dart';

abstract interface class ServicesRepository {
  Future<Either<Failure, ServiceCatalogue>> getCatalogue();
}
