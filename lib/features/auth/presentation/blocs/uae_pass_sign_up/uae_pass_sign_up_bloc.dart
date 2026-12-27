import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/registration_result.dart';
import '../../../domain/entities/uae_pass_sign_up_details.dart';
import '../../../domain/repositories/uae_pass_sign_up_repository.dart';

part 'uae_pass_sign_up_event.dart';
part 'uae_pass_sign_up_state.dart';

@injectable
class UaePassSignUpBloc extends Bloc<UaePassSignUpEvent, UaePassSignUpState> {
  UaePassSignUpBloc({
    required this.uaePassSignUpRepository,
    required this.session,
  }) : super(const UaePassSignUpInitial()) {
    on<UaePassSignUpRequested>(_onRequested);
  }

  // Bind queued actions to the session that initiated them.
  final _revisions = Expando<int>();
  @override
  void onEvent(UaePassSignUpEvent event) {
    super.onEvent(event);
    _revisions[event] = session.revision;
  }

  final AuthBloc session;
  final UaePassSignUpRepository uaePassSignUpRepository;

  Future<void> _onRequested(
    UaePassSignUpRequested event,
    Emitter<UaePassSignUpState> emit,
  ) async {
    final details = event.details;

    if (!details.acceptedTerms) return;
    if (isClosed || state is UaePassSignUpLoading) return;
    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    emit(UaePassSignUpLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(UaePassSignUpFailure(cancelled));
      return;
    }
    final result = await uaePassSignUpRepository.register(details);
    if (isClosed || emit.isDone) return;
    if (session.revision != sessionRevision) {
      emit(UaePassSignUpFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(UaePassSignUpFailure(failure, state.data)),
      (data) async {
        if (data case RegistrationAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone) {
            return;
          }
          if (failure != null) {
            emit(UaePassSignUpFailure(failure));
            return;
          }
        }
        emit(UaePassSignUpSuccessful(data));
      },
    );
  }
}
