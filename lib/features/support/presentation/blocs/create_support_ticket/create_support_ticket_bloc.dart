import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/support_ticket.dart';
import '../../../domain/repositories/support_repository.dart';

part 'create_support_ticket_event.dart';
part 'create_support_ticket_state.dart';

@injectable
class CreateSupportTicketBloc
    extends Bloc<CreateSupportTicketEvent, CreateSupportTicketState> {
  CreateSupportTicketBloc({required this.supportRepository})
    : super(const CreateSupportTicketInitial()) {
    on<CreateSupportTicketRequested>(_onRequested);
    on<CreateSupportTicketReset>(_onReset);
  }

  int _requestRevision = 0;
  final SupportRepository supportRepository;
  bool get supportsAttachments => supportRepository.supportsAttachments;

  Future<void> _onRequested(
    CreateSupportTicketRequested event,
    Emitter<CreateSupportTicketState> emit,
  ) async {
    final input = event.input;
    final screenshot = event.screenshot;

    if (isClosed || state is CreateSupportTicketLoading) return;
    final requestRevision = ++_requestRevision;
    emit(CreateSupportTicketLoading(state.data));
    final result = await supportRepository.createTicket(
      input,
      screenshot: screenshot,
    );
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(CreateSupportTicketFailure(failure, state.data)),
      (data) => emit(CreateSupportTicketSuccessful(data)),
    );
  }

  void _onReset(
    CreateSupportTicketReset event,
    Emitter<CreateSupportTicketState> emit,
  ) {
    ++_requestRevision;
    emit(const CreateSupportTicketInitial());
  }
}
