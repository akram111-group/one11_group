part of 'support_ticket_details_bloc.dart';

sealed class SupportTicketDetailsEvent {}

final class SupportTicketDetailsRequested extends SupportTicketDetailsEvent {
  SupportTicketDetailsRequested(this.reference);
  final String reference;
}

final class SupportTicketDetailsReset extends SupportTicketDetailsEvent {}

final class SupportTicketScreenshotRequested
    extends SupportTicketDetailsEvent {}
