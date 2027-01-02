import 'dart:typed_data';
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
    on<SupportTicketReadRequested>(_onRead);
    on<SupportTicketReplyRequested>(_onReply);
    on<SupportTicketAttachmentRequested>(_onAttachment);
    on<SupportTicketSaveFinished>(_onSaveFinished);
    on<SupportTicketDetailsReset>(_onReset);
  }

  int _requestRevision = 0;
  final SupportRepository supportRepository;

  Future<void> _onRequested(
    SupportTicketDetailsRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final reference = event.reference;

    if (isClosed || state.busy) return;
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
        state.busy ||
        (state as SupportTicketDetailsSuccessful).image != null) {
      return;
    }
    final revision = ++_requestRevision;
    emit(SupportScreenshotLoading(ticket));
    final result = await supportRepository.getScreenshot(ticket.id);
    if (emit.isDone || revision != _requestRevision) return;
    result.fold(
      (_) => emit(SupportScreenshotFailure(ticket)),
      (image) => emit(SupportTicketDetailsSuccessful(ticket, image: image)),
    );
  }

  SupportTicketDetailsSuccessful? get _ready {
    final current = state;
    return current is SupportTicketDetailsSuccessful && !current.busy
        ? current
        : null;
  }

  Future<void> _onRead(
    SupportTicketReadRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final ready = _ready;
    final ticket = ready?.data;
    if (ready == null || ticket == null || !ticket.hasNewReply) return;
    final revision = ++_requestRevision;
    emit(SupportTicketReading(ticket, image: ready.image));
    final result = await supportRepository.markRead(ticket.id);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    emit(
      result.getOrElse(() => false)
          ? SupportTicketDetailsSuccessful(
              ticket.updated(read: true),
              image: ready.image,
            )
          : SupportTicketReadFailure(ticket, image: ready.image),
    );
  }

  Future<void> _onReply(
    SupportTicketReplyRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final ready = _ready;
    final ticket = ready?.data;
    if (ready == null ||
        ticket == null ||
        !ticket.canReply ||
        (event.body.trim().isEmpty && event.attachment == null)) {
      return;
    }
    final revision = ++_requestRevision;
    emit(SupportTicketSending(ticket, image: ready.image));
    final result = await supportRepository.reply(
      ticket,
      event.body.trim(),
      attachment: event.attachment,
    );
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold((failure) {
      if (failure is ServerFailure && failure.statusCode == 409) {
        emit(
          SupportTicketDetailsSuccessful(
            ticket.updated(status: SupportTicketStatus.closed, canReply: false),
            image: ready.image,
          ),
        );
        return;
      }
      emit(SupportTicketReplyFailure(ticket, failure, image: ready.image));
    }, (updated) => emit(SupportTicketReplySent(updated, image: ready.image)));
  }

  Future<void> _onAttachment(
    SupportTicketAttachmentRequested event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    final ready = _ready;
    final ticket = ready?.data;
    if (ready == null || ticket == null) return;
    final file = event.file;
    if (ticket.initialAttachment != file &&
        !ticket.comments.any((m) => m.attachment == file)) {
      return;
    }
    final revision = ++_requestRevision;
    emit(SupportTicketDownloading(ticket, file, image: ready.image));
    final result = await supportRepository.attachment(ticket.id, file);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (_) => emit(SupportTicketDownloadFailure(ticket, image: ready.image)),
      (bytes) =>
          emit(SupportTicketFileReady(ticket, file, bytes, image: ready.image)),
    );
  }

  void _onSaveFinished(
    SupportTicketSaveFinished event,
    Emitter<SupportTicketDetailsState> emit,
  ) {
    final current = state;
    if (current is! SupportTicketFileReady) return;
    emit(
      event.failed
          ? SupportTicketDownloadFailure(current.data!, image: current.image)
          : SupportTicketDetailsSuccessful(current.data!, image: current.image),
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
