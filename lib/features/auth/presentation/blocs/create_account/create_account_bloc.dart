import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/registration_details.dart';
import '../../../domain/entities/registration_result.dart';
import '../../../domain/repositories/registration_repository.dart';

part 'create_account_event.dart';
part 'create_account_state.dart';

@injectable
class CreateAccountBloc extends Bloc<CreateAccountEvent, CreateAccountState> {
  CreateAccountBloc({
    required this.registrationRepository,
    required this.session,
  }) : super(const CreateAccountInitial()) {
    on<CreateAccountRequested>(_onRequested);
    on<CreateAccountWithUaePassRequested>(_onWithUaePassRequested);
  }

  // Bind queued actions to the session that initiated them.
  final _revisions = Expando<int>();
  @override
  void onEvent(CreateAccountEvent event) {
    super.onEvent(event);
    _revisions[event] = session.revision;
  }

  final AuthBloc session;
  final RegistrationRepository registrationRepository;
  DateTime? _retryAt;
  DateTime? get retryAt => _retryAt;

  Future<void> _onRequested(
    CreateAccountRequested event,
    Emitter<CreateAccountState> emit,
  ) async {
    final details = event.details;

    if (!details.acceptedTerms ||
        (_retryAt?.isAfter(DateTime.now()) ?? false)) {
      return;
    }
    if (isClosed || state is CreateAccountLoading) return;
    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    emit(CreateAccountLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(CreateAccountFailure(cancelled));
      return;
    }
    final result = await _register(details);
    if (isClosed || emit.isDone) return;
    if (session.revision != sessionRevision) {
      emit(CreateAccountFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(CreateAccountFailure(failure, state.data)),
      (data) async {
        if (data case RegistrationAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone) {
            return;
          }
          if (failure != null) {
            emit(CreateAccountFailure(failure));
            return;
          }
        }
        emit(CreateAccountSuccessful(data));
      },
    );
  }

  Future<Either<Failure, RegistrationResult>> _register(
    RegistrationDetails details,
  ) async {
    final result = await registrationRepository.register(details);
    if (!isClosed) {
      result.fold((failure) {
        if (failure is ServerFailure &&
            failure.errorCode == ServerErrorCode.tooManyRequests) {
          final wait = failure.retryAfter ?? const Duration(minutes: 1);
          _retryAt = DateTime.now().add(
            wait < const Duration(minutes: 1)
                ? const Duration(minutes: 1)
                : wait,
          );
        }
      }, (_) {});
    }
    return result;
  }

  Future<void> _onWithUaePassRequested(
    CreateAccountWithUaePassRequested event,
    Emitter<CreateAccountState> emit,
  ) async {
    final acceptedTerms = event.acceptedTerms;

    if (!acceptedTerms) return;
    if (isClosed || state is CreateAccountLoading) return;
    final sessionRevision = _revisions[event]!;
    const cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
    emit(CreateAccountLoading(state.data));
    if (session.revision != sessionRevision) {
      emit(CreateAccountFailure(cancelled));
      return;
    }
    final result = await registrationRepository.registerWithUaePass(
      acceptedTerms: acceptedTerms,
    );
    if (isClosed || emit.isDone) return;
    if (session.revision != sessionRevision) {
      emit(CreateAccountFailure(cancelled));
      return;
    }
    await result.fold<Future<void>>(
      (failure) async => emit(CreateAccountFailure(failure, state.data)),
      (data) async {
        if (data case RegistrationAuthenticated(:final tokens)) {
          final failure = await session.saveSession(tokens);
          if (isClosed || emit.isDone) {
            return;
          }
          if (failure != null) {
            emit(CreateAccountFailure(failure));
            return;
          }
        }
        emit(CreateAccountSuccessful(data));
      },
    );
  }
}
