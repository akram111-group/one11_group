import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/domain/repositories/portal_access_repository.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';

part 'support_access_event.dart';
part 'support_access_state.dart';

@injectable
class SupportAccessBloc extends Bloc<SupportAccessEvent, SupportAccessState> {
  SupportAccessBloc({required this.portalAccessRepository, required this.auth})
    : super(const SupportAccessInitial()) {
    on<SupportAccessRequested>(_onRequested);
    on<SupportAccessCleared>(_onCleared);
  }

  final PortalAccessRepository portalAccessRepository;
  final AuthBloc auth;
  bool current(int revision) =>
      !isClosed &&
      auth.revision == revision &&
      auth.state == AuthStatus.authenticated;

  Future<void> _onRequested(
    SupportAccessRequested event,
    Emitter<SupportAccessState> emit,
  ) async {
    if (!current(event.revision)) return;
    emit(const SupportAccessLoading());
    final result = await portalAccessRepository.check(PortalFeature.support);
    if (isClosed || emit.isDone || !current(event.revision)) return;
    result.fold(
      (failure) => emit(SupportAccessFailure(failure)),
      (_) => emit(const SupportAccessSuccessful()),
    );
  }

  Future<void> _onCleared(
    SupportAccessCleared event,
    Emitter<SupportAccessState> emit,
  ) async {
    emit(const SupportAccessInitial());
  }
}
