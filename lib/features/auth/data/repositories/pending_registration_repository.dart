import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/registration_details.dart';
import '../../domain/entities/registration_result.dart';
import '../../domain/repositories/registration_repository.dart';

/// Replace this binding after the API/UAE PASS contracts are supplied.
/// No fake account, verification reference, OTP, or network request is created.
@LazySingleton(as: RegistrationRepository)
class PendingRegistrationRepository extends BaseRepositoryImpl
    implements RegistrationRepository {
  static const _unavailable = Left<Failure, RegistrationResult>(
    ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
  );

  @override
  Future<Either<Failure, RegistrationResult>> register(
    RegistrationDetails details,
  ) async => _unavailable;

  @override
  Future<Either<Failure, RegistrationResult>> registerWithUaePass({
    required bool acceptedTerms,
  }) async => _unavailable;
}
