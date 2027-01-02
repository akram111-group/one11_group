import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/auth/domain/entities/registration_details.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/domain/repositories/registration_repository.dart';
import 'package:one11_group/injection.dart';

/// Native UI tests must not create real accounts or notify the backend Owners.
class RegistrationFixture implements RegistrationRepository {
  RegistrationDetails? last;
  int calls = 0;
  @override
  Future<Either<Failure, RegistrationResult>> register(
    RegistrationDetails details,
  ) async {
    calls++;
    last = details;
    return const Right(RegistrationCreated());
  }

  @override
  Future<Either<Failure, RegistrationResult>> registerWithUaePass({
    required bool acceptedTerms,
  }) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));

  static Future<RegistrationFixture> install() async {
    await getIt.unregister<RegistrationRepository>();
    final fixture = RegistrationFixture();
    getIt.registerSingleton<RegistrationRepository>(fixture);
    return fixture;
  }
}
