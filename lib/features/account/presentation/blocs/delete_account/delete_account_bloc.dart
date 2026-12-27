import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/repositories/account_deletion_repository.dart';

part 'delete_account_event.dart';
part 'delete_account_state.dart';

@injectable
class DeleteAccountBloc extends Bloc<DeleteAccountEvent, DeleteAccountState> {
  DeleteAccountBloc({
    required this.accountDeletionRepository,
    required this.auth,
  }) : _sessionRevision = auth.revision,
       super(const DeleteAccountInitial()) {
    on<DeleteAccountRequested>(_onRequested);
  }

  final AccountDeletionRepository accountDeletionRepository;
  final AuthBloc auth;
  int _sessionRevision;
  bool _deleted = false, _cleared = false;
  bool get cleanupPending =>
      _deleted && !_cleared && auth.revision == _sessionRevision;

  Future<void> _onRequested(
    DeleteAccountRequested event,
    Emitter<DeleteAccountState> emit,
  ) async {
    if (isClosed || state is DeleteAccountLoading || _cleared) return;
    emit(DeleteAccountLoading(state.data));
    Future<Either<Failure, Unit>> request() async {
      // Bind confirmation to the account that opened the dialog.
      if (auth.revision != _sessionRevision ||
          auth.state != AuthStatus.authenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      if (!_deleted) {
        final result = await accountDeletionRepository.deleteOwnAccount();
        if (auth.revision != _sessionRevision) {
          final expired = result.fold(
            (f) => f is ServerFailure && f.statusCode == 401,
            (_) => false,
          );
          if (expired && auth.state == AuthStatus.unauthenticated) {
            return result;
          }
          return const Left(
            ServerFailure(errorCode: ServerErrorCode.cancelled),
          );
        }
        if (result.isLeft()) return result;
        _deleted = true;
      }
      final beforeClear = auth.revision;
      try {
        await auth.signOut();
      } on Exception {
        // A retry only clears this deleted account's local session; it must not
        // issue DELETE again or clear a newer account's token.
        if (auth.revision == beforeClear + 1) {
          _sessionRevision = auth.revision;
        }
        return const Left(CacheFailure());
      }
      if (auth.state != AuthStatus.unauthenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      _cleared = true;
      return const Right(unit);
    }

    final result = await request();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(DeleteAccountFailure(failure, state.data)),
      (data) => emit(DeleteAccountSuccessful(data)),
    );
  }
}
