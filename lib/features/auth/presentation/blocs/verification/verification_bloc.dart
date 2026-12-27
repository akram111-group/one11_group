import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/sign_in_result.dart';
import '../../../domain/repositories/verification_repository.dart';

part 'verification_event.dart';
part 'verification_state.dart';

@injectable
class VerificationBloc extends Bloc<VerificationEvent, VerificationState> {
  VerificationBloc({
    required this.verificationRepository,
    required this.session,
    @factoryParam required this.challenge,
  }) : super(const VerificationInitial()) {
    on<VerificationSubmitted>(_onSubmitted);
    on<VerificationResendRequested>(_onResendRequested);
  }

  // Bind queued actions to the session that initiated them.
  final _revisions = Expando<int>();
  @override
  void onEvent(VerificationEvent event) {
    super.onEvent(event);
    _revisions[event] = session.revision;
  }

  final AuthBloc session;
  final VerificationRepository verificationRepository;
  final SignInVerificationRequired challenge;
  bool resending = false;

  Future<void> _onSubmitted(
    VerificationSubmitted event,
    Emitter<VerificationState> emit,
  ) async {
    final code = event.code;

    if (isClosed || state is VerificationLoading) return;
    resending = false;

    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    emit(VerificationLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(VerificationFailure(cancelled));
      return;
    }
    final result = (await verificationRepository.verify(
      challenge,
      code,
    )).map((tokens) => SignInAuthenticated(tokens));
    if (isClosed || emit.isDone) return;
    if (session.revision != sessionRevision) {
      emit(VerificationFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(VerificationFailure(failure, state.data)),
      (data) async {
        if (data case SignInAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone) {
            return;
          }
          if (failure != null) {
            emit(VerificationFailure(failure));
            return;
          }
        }
        emit(VerificationSuccessful(data));
      },
    );
  }

  Future<void> _onResendRequested(
    VerificationResendRequested event,
    Emitter<VerificationState> emit,
  ) async {
    if (isClosed || state is VerificationLoading) return;
    resending = true;

    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    emit(VerificationLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(VerificationFailure(cancelled));
      return;
    }
    final result = (await verificationRepository.resend(
      challenge,
    )).map((_) => challenge);
    if (isClosed || emit.isDone) return;
    if (session.revision != sessionRevision) {
      emit(VerificationFailure(cancelled));
      return;
    }
    result.fold(
      (failure) => emit(VerificationFailure(failure, state.data)),
      (data) => emit(VerificationSuccessful(data)),
    );
  }
}
