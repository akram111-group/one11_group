import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/safety_box_pin_status.dart';
import '../../../domain/repositories/safety_box_repository.dart';

part 'safety_box_access_event.dart';
part 'safety_box_access_state.dart';

@injectable
class SafetyBoxAccessBloc
    extends Bloc<SafetyBoxAccessEvent, SafetyBoxAccessState> {
  SafetyBoxAccessBloc({required this.safetyBoxRepository})
    : super(const SafetyBoxAccessInitial()) {
    on<SafetyBoxAccessRequested>(_onRequested);
    on<SafetyBoxPinCreated>(_onPinCreated);
  }

  final SafetyBoxRepository safetyBoxRepository;

  void _onPinCreated(
    SafetyBoxPinCreated event,
    Emitter<SafetyBoxAccessState> emit,
  ) {
    if (state.data == SafetyBoxPinStatus.notSet) {
      emit(const SafetyBoxAccessSuccessful(SafetyBoxPinStatus.configured));
    }
  }

  Future<void> _onRequested(
    SafetyBoxAccessRequested event,
    Emitter<SafetyBoxAccessState> emit,
  ) async {
    if (isClosed || state is SafetyBoxAccessLoading) return;
    emit(SafetyBoxAccessLoading(state.data));
    final result = await safetyBoxRepository.getPinStatus();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(SafetyBoxAccessFailure(failure, state.data)),
      (data) => emit(SafetyBoxAccessSuccessful(data)),
    );
  }
}
