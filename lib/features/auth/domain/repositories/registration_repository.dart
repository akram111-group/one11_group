import 'package:dartz/dartz.dart';

import '../../../../core/domain/entities/failures.dart';
import '../entities/registration_details.dart';
import '../entities/registration_result.dart';

abstract interface class RegistrationRepository {
  Future<Either<Failure, RegistrationResult>> register(
    RegistrationDetails details,
  );
  Future<Either<Failure, RegistrationResult>> registerWithUaePass({
    required bool acceptedTerms,
  });
}
