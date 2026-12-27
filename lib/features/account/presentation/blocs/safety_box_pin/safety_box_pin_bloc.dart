import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../../domain/entities/safety_box_pin.dart';
import '../../../domain/repositories/account_repository.dart';

part 'safety_box_pin_event.dart';
part 'safety_box_pin_state.dart';

@injectable
class SafetyBoxPinBloc extends Bloc<SafetyBoxPinEvent, SafetyBoxPinState> {
  SafetyBoxPinBloc({required this.accountRepository})
    : super(const SafetyBoxPinInitial()) {
    on<SafetyBoxPinSaveRequested>(_onSaveRequested);
  }

  final AccountRepository accountRepository;

  Future<void> _onSaveRequested(
    SafetyBoxPinSaveRequested event,
    Emitter<SafetyBoxPinState> emit,
  ) async {
    final pin = event.pin;

    if (isClosed || state is SafetyBoxPinLoading) return;
    emit(SafetyBoxPinLoading(state.data));
    final result = await accountRepository.saveSafetyBoxPin(pin);
    if (isClosed || emit.isDone) return;
    result.fold((failure) => emit(SafetyBoxPinFailure(failure, state.data)), (
      status,
    ) {
      if (status != SafetyBoxPinStatus.configured) {
        emit(
          SafetyBoxPinFailure(
            const ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
            state.data,
          ),
        );
        return;
      }
      emit(SafetyBoxPinSuccessful(status));
    });
  }
}
