import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import '../../../data/services/biometric_login_service.dart';

part 'biometric_access_event.dart';
part 'biometric_access_state.dart';

@injectable
class BiometricAccessBloc
    extends Bloc<BiometricAccessEvent, BiometricAccessState> {
  BiometricAccessBloc({required this.biometricLoginService})
    : super(const BiometricAccessInitial()) {
    on<BiometricAccessRequested>(_onRequested);
    on<BiometricLoginRequested>(_onBiometricLoginRequested);
    on<BiometricPreferenceRequested>(_onBiometricPreferenceRequested);
  }

  final BiometricLoginService biometricLoginService;

  Future<void> _onRequested(
    BiometricAccessRequested event,
    Emitter<BiometricAccessState> emit,
  ) async {
    if (state is BiometricAccessLoading) return;
    emit(const BiometricAccessLoading());
    try {
      final enabled = event.forSignIn
          ? await biometricLoginService.canLogin()
          : await biometricLoginService.isEnabled();
      if (isClosed || emit.isDone) return;
      final types = enabled
          ? await biometricLoginService.availableBiometrics()
          : <BiometricType>[];
      if (!isClosed && !emit.isDone) {
        emit(BiometricAccessReady(enabled, List.unmodifiable(types)));
      }
    } on Exception {
      if (!isClosed && !emit.isDone) {
        emit(const BiometricAccessReady(false, []));
      }
    }
  }

  Future<void> _onBiometricLoginRequested(
    BiometricLoginRequested event,
    Emitter<BiometricAccessState> emit,
  ) async {
    if (state is BiometricAccessLoading) return;
    emit(const BiometricAccessLoading());
    final result = await biometricLoginService.login(event.reason);
    if (!isClosed && !emit.isDone) emit(BiometricAccessCompleted(result));
  }

  Future<void> _onBiometricPreferenceRequested(
    BiometricPreferenceRequested event,
    Emitter<BiometricAccessState> emit,
  ) async {
    if (state is BiometricAccessLoading) return;
    emit(const BiometricAccessLoading());
    final result = event.enable
        ? await biometricLoginService.enable(event.reason)
        : await biometricLoginService.disable();
    if (!isClosed && !emit.isDone) emit(BiometricAccessCompleted(result));
  }
}
