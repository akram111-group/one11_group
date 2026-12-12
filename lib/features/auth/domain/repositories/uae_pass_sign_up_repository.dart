import 'package:dartz/dartz.dart';

import '../../../../core/domain/entities/failures.dart';
import '../entities/registration_result.dart';
import '../entities/uae_pass_sign_up_details.dart';

abstract interface class UaePassSignUpRepository {
  Future<Either<Failure, RegistrationResult>> register(
    UaePassSignUpDetails details,
  );
}
