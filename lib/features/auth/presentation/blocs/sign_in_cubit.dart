import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/models/session_tokens.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/repositories/sign_in_repository.dart';

@injectable
class SignInCubit extends RequestCubit<SessionTokens> {
  SignInCubit(this._repository, this._auth);

  final SignInRepository _repository;
  final AuthCubit _auth;

  Future<void> signIn(SignInCredentials credentials) =>
      _authenticate(() => _repository.signIn(credentials));

  Future<void> signInWithUaePass() =>
      _authenticate(_repository.signInWithUaePass);

  Future<void> _authenticate(
    Future<Either<Failure, SessionTokens>> Function() request,
  ) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final authRevision = _auth.revision;
    await run(() async {
      final result = await request();
      if (isClosed) return result;
      if (_auth.revision != authRevision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      return result.fold((failure) async => Left(failure), (tokens) async {
        try {
          await _auth.signIn(tokens);
          return Right(tokens);
        } on Exception {
          return const Left(CacheFailure());
        }
      });
    });
  }
}
