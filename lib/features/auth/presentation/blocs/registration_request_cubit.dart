import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/registration_result.dart';

/// Shared lifecycle/session handling for account-creation entry points.
abstract class RegistrationRequestCubit
    extends RequestCubit<RegistrationResult> {
  RegistrationRequestCubit(this._auth);
  final AuthCubit _auth;

  @protected
  Future<void> runRegistration(
    Future<Either<Failure, RegistrationResult>> Function() request,
  ) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final revision = _auth.revision;
    await run(() async {
      final result = await request();
      if (isClosed) return result;
      if (_auth.revision != revision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      return result.fold((failure) async => Left(failure), (outcome) async {
        if (outcome case RegistrationAuthenticated(:final tokens)) {
          try {
            if (!await _auth.signIn(tokens)) {
              return const Left(
                ServerFailure(errorCode: ServerErrorCode.cancelled),
              );
            }
          } on Exception {
            return const Left(CacheFailure());
          }
        }
        return Right(outcome);
      });
    });
  }
}
