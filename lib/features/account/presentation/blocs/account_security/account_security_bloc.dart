import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../../core/utils/biometric_utils.dart';
import '../../../domain/entities/password_change.dart';
import '../../../domain/entities/pin_reset_token.dart';
import '../../../domain/entities/safety_box_pin.dart';
import '../../../domain/repositories/account_security_repository.dart';

part 'account_security_event.dart';
part 'account_security_state.dart';

@injectable
class AccountSecurityBloc
    extends Bloc<AccountSecurityEvent, AccountSecurityState> {
  AccountSecurityBloc({
    required this.repository,
    required this.auth,
    required this.biometrics,
  }) : super(const AccountSecurityInitial()) {
    on<AccountSecurityPasswordChangeRequested>(_onPasswordChangeRequested);
    on<AccountSecurityPinChangeRequested>(_onPinChangeRequested);
    on<AccountSecurityResetConfirmed>(_onResetConfirmed);
  }

  final AccountSecurityRepository repository;
  final AuthBloc auth;
  final BiometricUtils biometrics;
  Future<void> _submit(
    Emitter<AccountSecurityState> emit,
    Future<Either<Failure, Unit>> Function() request,
  ) async {
    if (isClosed || state is AccountSecurityLoading) return;
    emit(AccountSecurityLoading(state.data));
    final result = await request();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(AccountSecurityFailure(failure, state.data)),
      (data) => emit(AccountSecuritySuccessful(data)),
    );
  }

  Future<void> _onPasswordChangeRequested(
    AccountSecurityPasswordChangeRequested event,
    Emitter<AccountSecurityState> emit,
  ) async {
    final input = event.input;

    await _submit(emit, () => repository.changePassword(input));
  }

  Future<void> _onPinChangeRequested(
    AccountSecurityPinChangeRequested event,
    Emitter<AccountSecurityState> emit,
  ) async {
    final current = event.current;
    final replacement = event.replacement;

    await _submit(
      emit,
      () async =>
          (await repository.changePin(current, replacement)).map((_) => unit),
    );
  }

  Future<void> _onResetConfirmed(
    AccountSecurityResetConfirmed event,
    Emitter<AccountSecurityState> emit,
  ) async {
    if (isClosed ||
        state is AccountSecurityLoading ||
        state is AccountSecuritySuccessful) {
      return;
    }
    bool sameSession() =>
        auth.state == AuthStatus.authenticated &&
        auth.revision == event.sessionRevision;
    if (!sameSession()) return;
    emit(const AccountSecurityLoading());
    final confirmation = await biometrics.confirmDeviceOwner(event.reason);
    if (isClosed || emit.isDone) return;
    if (!sameSession()) {
      emit(const AccountSecurityInitial());
      return;
    }
    // Only a confirmed absence of device credentials permits email-only reset.
    if (!confirmation.permitsPinReset) {
      emit(AccountSecurityResetBlocked(confirmation));
      return;
    }
    final result = await repository.confirmPinReset(event.token);
    if (isClosed || emit.isDone) return;
    if (!sameSession()) {
      emit(const AccountSecurityInitial());
      return;
    }
    result.fold(
      (failure) => emit(AccountSecurityFailure(failure, null)),
      (_) => emit(const AccountSecuritySuccessful(unit)),
    );
  }
}
