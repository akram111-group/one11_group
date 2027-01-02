import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/sign_in_result.dart';
import '../../../domain/repositories/password_recovery_repository.dart';

part 'password_recovery_event.dart';
part 'password_recovery_state.dart';

@injectable
class PasswordRecoveryBloc
    extends Bloc<PasswordRecoveryEvent, PasswordRecoveryState> {
  PasswordRecoveryBloc({required this.passwordRecoveryRepository})
    : super(const PasswordRecoveryInitial()) {
    on<PasswordRecoveryCodeRequested>(_onCodeRequested);
    on<PasswordRecoveryResendRequested>(_onResendRequested);
    on<PasswordRecoveryVerificationRequested>(_onVerificationRequested);
    on<PasswordRecoveryBackRequested>(_onBackRequested);
    on<PasswordRecoveryChangeRequested>(_onChangeRequested);
  }

  final PasswordRecoveryRepository passwordRecoveryRepository;

  Future<void> _onCodeRequested(
    PasswordRecoveryCodeRequested event,
    Emitter<PasswordRecoveryState> emit,
  ) async {
    if (isClosed ||
        state is PasswordRecoveryLoading ||
        state is PasswordRecoverySuccessful ||
        state.step != PasswordRecoveryStep.identity) {
      return;
    }
    emit(PasswordRecoveryLoading(state));
    final result = await passwordRecoveryRepository.requestCode(
      event.destination,
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PasswordRecoveryFailure(failure, state)),
      (_) => emit(PasswordRecoveryCodeSent(event.destination)),
    );
  }

  Future<void> _onResendRequested(
    PasswordRecoveryResendRequested event,
    Emitter<PasswordRecoveryState> emit,
  ) async {
    if (isClosed ||
        state is PasswordRecoveryLoading ||
        state is PasswordRecoverySuccessful ||
        state.step != PasswordRecoveryStep.verification) {
      return;
    }
    emit(PasswordRecoveryLoading(state));
    final result = await passwordRecoveryRepository.resend();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PasswordRecoveryFailure(failure, state)),
      (_) => emit(PasswordRecoveryCodeSent(state.destination!, resent: true)),
    );
  }

  Future<void> _onVerificationRequested(
    PasswordRecoveryVerificationRequested event,
    Emitter<PasswordRecoveryState> emit,
  ) async {
    if (isClosed ||
        state is PasswordRecoveryLoading ||
        state is PasswordRecoverySuccessful ||
        state.step != PasswordRecoveryStep.verification) {
      return;
    }
    emit(PasswordRecoveryLoading(state));
    final result = await passwordRecoveryRepository.verify(event.code);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PasswordRecoveryFailure(failure, state)),
      (_) => emit(PasswordRecoveryVerified(state.destination!)),
    );
  }

  void _onBackRequested(
    PasswordRecoveryBackRequested event,
    Emitter<PasswordRecoveryState> emit,
  ) {
    if (state is PasswordRecoveryLoading ||
        state is PasswordRecoverySuccessful ||
        state.step == PasswordRecoveryStep.identity) {
      return;
    }
    final toCode = state.step == PasswordRecoveryStep.password;
    passwordRecoveryRepository.clearVerification(keepDestination: toCode);
    emit(
      toCode
          ? PasswordRecoveryCodeSent(state.destination!)
          : const PasswordRecoveryInitial(),
    );
  }

  Future<void> _onChangeRequested(
    PasswordRecoveryChangeRequested event,
    Emitter<PasswordRecoveryState> emit,
  ) async {
    if (isClosed ||
        state is PasswordRecoveryLoading ||
        state is PasswordRecoverySuccessful ||
        state.step != PasswordRecoveryStep.password) {
      return;
    }
    emit(PasswordRecoveryLoading(state));
    final result = await passwordRecoveryRepository.changePassword(
      event.password,
      event.confirmation,
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PasswordRecoveryFailure(failure, state)),
      (_) => emit(const PasswordRecoverySuccessful()),
    );
  }

  @override
  Future<void> close() {
    passwordRecoveryRepository.dispose();
    return super.close();
  }
}
