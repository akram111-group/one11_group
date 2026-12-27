import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/support_ticket.dart';
import '../../../domain/repositories/support_repository.dart';

part 'support_tickets_event.dart';
part 'support_tickets_state.dart';

@injectable
class SupportTicketsBloc
    extends Bloc<SupportTicketsEvent, SupportTicketsState> {
  SupportTicketsBloc({required this.supportRepository})
    : super(const SupportTicketsInitial()) {
    on<SupportTicketsRequested>(_onRequested);
    on<SupportTicketsReset>(_onReset);
  }

  int _requestRevision = 0;
  final SupportRepository supportRepository;

  Future<void> _onRequested(
    SupportTicketsRequested event,
    Emitter<SupportTicketsState> emit,
  ) async {
    final refresh = event.refresh;

    if (isClosed || state is SupportTicketsLoading && !refresh) return;
    final requestRevision = ++_requestRevision;
    emit(SupportTicketsLoading(state.data));
    final result = await supportRepository.getTickets();
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SupportTicketsFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const SupportTicketsEmpty()
            : SupportTicketsSuccessful(data),
      ),
    );
  }

  void _onReset(SupportTicketsReset event, Emitter<SupportTicketsState> emit) {
    ++_requestRevision;
    emit(const SupportTicketsInitial());
  }
}
