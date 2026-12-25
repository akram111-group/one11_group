import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/repositories/account_deletion_repository.dart';

@injectable
class DeleteAccountCubit extends RequestCubit<Unit> {
  DeleteAccountCubit(this._repository, this._auth)
    : _sessionRevision = _auth.revision;
  final AccountDeletionRepository _repository;
  final AuthCubit _auth;
  int _sessionRevision;
  bool _deleted = false, _cleared = false;
  bool get cleanupPending =>
      _deleted && !_cleared && _auth.revision == _sessionRevision;

  Future<void> delete() async {
    if (isClosed || state.status == RequestStatus.loading || _cleared) return;
    await run(() async {
      // Bind confirmation to the account that opened the dialog.
      if (_auth.revision != _sessionRevision ||
          _auth.state != AuthStatus.authenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      if (!_deleted) {
        final result = await _repository.deleteOwnAccount();
        if (_auth.revision != _sessionRevision) {
          final expired = result.fold(
            (f) => f is ServerFailure && f.statusCode == 401,
            (_) => false,
          );
          if (expired && _auth.state == AuthStatus.unauthenticated) {
            return result;
          }
          return const Left(
            ServerFailure(errorCode: ServerErrorCode.cancelled),
          );
        }
        if (result.isLeft()) return result;
        _deleted = true;
      }
      final beforeClear = _auth.revision;
      try {
        await _auth.signOut();
      } on Exception {
        // A retry only clears this deleted account's local session; it must not
        // issue DELETE again or clear a newer account's token.
        if (_auth.revision == beforeClear + 1) {
          _sessionRevision = _auth.revision;
        }
        return const Left(CacheFailure());
      }
      if (_auth.state != AuthStatus.unauthenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      _cleared = true;
      return const Right(unit);
    });
  }
}
