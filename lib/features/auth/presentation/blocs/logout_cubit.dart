import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/repositories/logout_repository.dart';

@injectable
class LogoutCubit extends RequestCubit<Unit> {
  LogoutCubit(this._repository, this._auth);
  final LogoutRepository _repository;
  final AuthCubit _auth;

  Future<void> logout() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final revision = _auth.revision;
    await run(() async {
      final result = await _repository.logout();
      // A 401 may already have cleared this session in AuthInterceptor.
      if (_auth.revision != revision) {
        if (_auth.state == AuthStatus.unauthenticated) return const Right(unit);
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      try {
        await _auth.signOut();
      } on Exception {
        return const Left(CacheFailure());
      }
      // Local sign-out still completes offline; preserve the remote failure so
      // the UI can report that the server request was unsuccessful.
      return result.fold(
        (failure) => failure is ServerFailure && failure.statusCode == 401
            ? const Right(unit)
            : Left(failure),
        (_) => const Right(unit),
      );
    });
  }
}
