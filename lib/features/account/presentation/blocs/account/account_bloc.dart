import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/account_overview.dart';
import '../../../domain/repositories/account_repository.dart';

part 'account_event.dart';
part 'account_state.dart';

@injectable
class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc({required this.accountRepository})
    : super(const AccountInitial()) {
    on<AccountRequested>(_onRequested);
    on<AccountPreferencesChanged>(_onPreferencesChanged);
  }

  final AccountRepository accountRepository;

  Future<void> _onRequested(
    AccountRequested event,
    Emitter<AccountState> emit,
  ) async {
    if (isClosed || state is AccountLoading) return;
    emit(AccountLoading(state.data));
    final result = await accountRepository.getOverview();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(AccountFailure(failure, state.data)),
      (data) => emit(AccountSuccessful(data)),
    );
  }

  Future<void> _onPreferencesChanged(
    AccountPreferencesChanged event,
    Emitter<AccountState> emit,
  ) async {
    final biometricSignIn = event.biometricSignIn;
    final notifications = event.notifications;

    if (isClosed || state is AccountLoading || state.data == null) {
      return;
    }
    emit(AccountLoading(state.data));
    final result = await accountRepository.updatePreferences(
      biometricSignIn: biometricSignIn,
      notifications: notifications,
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(AccountFailure(failure, state.data)),
      (data) => emit(AccountSuccessful(data)),
    );
  }
}
