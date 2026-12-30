import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/support_ticket.dart';
import '../../../domain/repositories/support_repository.dart';

part 'support_ticket_details_event.dart';
part 'support_ticket_details_state.dart';

@injectable
class SupportTicketDetailsBloc
    extends Bloc<SupportTicketDetailsEvent, SupportTicketDetailsState> {
  SupportTicketDetailsBloc({required this.supportRepository})
    : super(const SupportTicketDetailsInitial()) {
    on<SupportTicketDetailsRequested>(_onRequested);
    on<SupportTicketScreenshotRequested>(_onScreenshot);
    on<SupportTicketDetailsReset>(_onReset);
  }

  int _requestRevision = 0;
  final SupportRepository supportRepository;

  Future<void> _onRequested(
    SupportTicketDetailsRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final reference = event.reference;

    if (isClosed || state is SupportTicketDetailsLoading) return;
    final requestRevision = ++_requestRevision;
    emit(SupportTicketDetailsLoading(state.data));
    final result = await supportRepository.getTicket(reference);
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SupportTicketDetailsFailure(failure, state.data)),
      (data) => emit(SupportTicketDetailsSuccessful(data)),
    );
  }

  Future<void> _onScreenshot(
    SupportTicketScreenshotRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final ticket = state.data;
    if (ticket == null ||
        !ticket.hasScreenshot ||
        state is! SupportTicketDetailsSuccessful ||
        state is SupportScreenshotLoading ||
        state is SupportScreenshotLoaded) {
      return;
    }
    final revision = ++_requestRevision;
    emit(SupportScreenshotLoading(ticket));
    final result = await supportRepository.getScreenshot(ticket.id);
    if (emit.isDone || revision != _requestRevision) return;
    result.fold(
      (_) => emit(SupportScreenshotFailure(ticket)),
      (image) => emit(SupportScreenshotLoaded(ticket, image)),
    );
  }

  void _onReset(
    SupportTicketDetailsReset event,
    Emitter<SupportTicketDetailsState> emit,
  ) {
    ++_requestRevision;
    emit(const SupportTicketDetailsInitial());
  }
}
