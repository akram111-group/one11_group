import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';

abstract class VisaNationalityRepository {
  Future<Either<Failure, String?>> load();
  Future<Either<Failure, String>> save(String countryCode);
}
