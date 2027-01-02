import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/application.dart';

abstract class ApplicationsRepository {
  Future<Either<Failure, List<ApplicationRecord>>> getApplications();
  Future<Either<Failure, ApplicationRecord>> getApplication(
    String id, {
    String? familyRoot,
  });
  Future<Either<Failure, List<ApplicationFee>>> getFees(String applicationId);
}
