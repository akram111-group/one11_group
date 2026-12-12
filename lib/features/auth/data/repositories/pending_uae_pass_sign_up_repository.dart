import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/registration_result.dart';
import '../../domain/entities/uae_pass_sign_up_details.dart';
import '../../domain/repositories/uae_pass_sign_up_repository.dart';

/// The UI is ready; provider initiation, verification and backend registration
/// must be implemented from the supplied API contract, never simulated locally.
@LazySingleton(as: UaePassSignUpRepository)
class PendingUaePassSignUpRepository extends BaseRepositoryImpl
    implements UaePassSignUpRepository {
  @override
  Future<Either<Failure, RegistrationResult>> register(
    UaePassSignUpDetails details,
  ) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
