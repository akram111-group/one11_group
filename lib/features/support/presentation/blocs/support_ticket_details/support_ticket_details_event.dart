part of 'support_ticket_details_bloc.dart';

sealed class SupportTicketDetailsEvent {}

final class SupportTicketDetailsRequested extends SupportTicketDetailsEvent {
  SupportTicketDetailsRequested(this.reference);
  final String reference;
}

final class SupportTicketDetailsReset extends SupportTicketDetailsEvent {}

final class SupportTicketScreenshotRequested
    extends SupportTicketDetailsEvent {}

final class SupportTicketReadRequested extends SupportTicketDetailsEvent {}

final class SupportTicketReplyRequested extends SupportTicketDetailsEvent {
  SupportTicketReplyRequested(this.body, {this.attachment});
  final String body;
  final SupportReplyFile? attachment;
}

final class SupportTicketAttachmentRequested extends SupportTicketDetailsEvent {
  SupportTicketAttachmentRequested(this.file);
  final SupportAttachment file;
}

final class SupportTicketSaveFinished extends SupportTicketDetailsEvent {
  SupportTicketSaveFinished({required this.failed});
  final bool failed;
}
