import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/repositories/logout_repository.dart';

part 'logout_event.dart';
part 'logout_state.dart';

@injectable
class LogoutBloc extends Bloc<LogoutEvent, LogoutState> {
  LogoutBloc({required this.logoutRepository, required this.auth})
    : super(const LogoutInitial()) {
    on<LogoutRequested>(_onRequested);
  }

  final LogoutRepository logoutRepository;
  // Bind queued actions to the session that initiated them.
  final _revisions = Expando<int>();
  @override
  void onEvent(LogoutEvent event) {
    super.onEvent(event);
    _revisions[event] = auth.revision;
  }

  final AuthBloc auth;

  Future<void> _onRequested(
    LogoutRequested event,
    Emitter<LogoutState> emit,
  ) async {
    if (isClosed || state is LogoutLoading) return;
    final revision = _revisions[event]!;
    emit(LogoutLoading(state.data));
    Future<Either<Failure, Unit>> request() async {
      if (auth.revision != revision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      final result = await logoutRepository.logout();
      // A 401 may already have cleared this session in AuthInterceptor.
      if (auth.revision != revision) {
        if (auth.state == AuthStatus.unauthenticated) return const Right(unit);
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      try {
        await auth.signOut();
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
    }

    final result = await request();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(LogoutFailure(failure, state.data)),
      (data) => emit(LogoutSuccessful(data)),
    );
  }
}
