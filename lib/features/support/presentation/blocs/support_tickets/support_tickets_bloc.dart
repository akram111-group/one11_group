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
    on<SupportTicketsMoreRequested>(_onMore);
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
    emit(SupportTicketsLoading(state.page));
    final result = await supportRepository.getTickets();
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SupportTicketsFailure(failure, state.page)),
      (data) => emit(SupportTicketsSuccessful(data)),
    );
  }

  Future<void> _onMore(
    SupportTicketsMoreRequested event,
    Emitter<SupportTicketsState> emit,
  ) async {
    final previous = state.page;
    if (previous == null ||
        !previous.hasMore ||
        state is! SupportTicketsSuccessful ||
        state is SupportTicketsLoadingMore) {
      return;
    }
    final revision = ++_requestRevision;
    emit(SupportTicketsLoadingMore(previous));
    final result = await supportRepository.getTickets(page: previous.page + 1);
    if (emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(SupportTicketsMoreFailure(previous, failure)),
      (next) {
        final indexed = {
          for (final ticket in [...previous.tickets, ...next.tickets])
            ticket.id: ticket,
        };
        emit(
          SupportTicketsSuccessful(
            SupportTicketPage(
              tickets: indexed.values.toList(),
              page: next.page,
              lastPage: next.lastPage,
              total: next.total,
            ),
          ),
        );
      },
    );
  }

  void _onReset(SupportTicketsReset event, Emitter<SupportTicketsState> emit) {
    ++_requestRevision;
    emit(const SupportTicketsInitial());
  }
}
