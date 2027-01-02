import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/sign_in_credentials.dart';
import '../../../domain/entities/sign_in_result.dart';
import '../../../domain/repositories/sign_in_repository.dart';

part 'sign_in_event.dart';
part 'sign_in_state.dart';

@injectable
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc({required this.signInRepository, required this.session})
    : super(const SignInInitial()) {
    on<SignInRequested>(_onRequested);
    on<SignInWithUaePassRequested>(_onWithUaePassRequested);
    on<SignInReset>(_onReset);
  }

  int _requestRevision = 0;
  // Bind queued actions to the session that initiated them.
  final _revisions = Expando<int>();
  @override
  void onEvent(SignInEvent event) {
    super.onEvent(event);
    _revisions[event] = session.revision;
  }

  final AuthBloc session;
  final SignInRepository signInRepository;

  Future<void> _onRequested(
    SignInRequested event,
    Emitter<SignInState> emit,
  ) async {
    final credentials = event.credentials;

    if (isClosed || state is SignInLoading) return;
    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    final requestRevision = ++_requestRevision;
    emit(SignInLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(SignInFailure(cancelled));
      return;
    }
    final result = await signInRepository.signIn(credentials);
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    if (session.revision != sessionRevision) {
      emit(SignInFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(SignInFailure(failure, state.data)),
      (data) async {
        if (data case SignInAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone || requestRevision != _requestRevision) {
            return;
          }
          if (failure != null) {
            emit(SignInFailure(failure));
            return;
          }
        }
        emit(SignInSuccessful(data));
      },
    );
  }

  Future<void> _onWithUaePassRequested(
    SignInWithUaePassRequested event,
    Emitter<SignInState> emit,
  ) async {
    if (isClosed || state is SignInLoading) return;
    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    final requestRevision = ++_requestRevision;
    emit(SignInLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(SignInFailure(cancelled));
      return;
    }
    final result = await signInRepository.signInWithUaePass();
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    if (session.revision != sessionRevision) {
      emit(SignInFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(SignInFailure(failure, state.data)),
      (data) async {
        if (data case SignInAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone || requestRevision != _requestRevision) {
            return;
          }
          if (failure != null) {
            emit(SignInFailure(failure));
            return;
          }
        }
        emit(SignInSuccessful(data));
      },
    );
  }

  void _onReset(SignInReset event, Emitter<SignInState> emit) {
    ++_requestRevision;
    emit(const SignInInitial());
  }
}
