import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/sign_in_result.dart';

abstract class AuthenticationRequestCubit extends RequestCubit<SignInResult> {
  AuthenticationRequestCubit(this._auth);
  final AuthCubit _auth;
  int _attempt = 0;

  @override
  void reset() {
    ++_attempt;
    super.reset();
  }

  @protected
  Future<void> runAuthentication(
    Future<Either<Failure, SignInResult>> Function() request,
  ) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final authRevision = _auth.revision;
    final attempt = ++_attempt;
    await run(() async {
      final result = await request();
      if (isClosed || attempt != _attempt || _auth.revision != authRevision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      return result.fold((failure) async => Left(failure), (outcome) async {
        if (outcome case SignInAuthenticated(:final tokens)) {
          try {
            final saved = await _auth.signIn(tokens);
            if (!saved || isClosed || attempt != _attempt) {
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
