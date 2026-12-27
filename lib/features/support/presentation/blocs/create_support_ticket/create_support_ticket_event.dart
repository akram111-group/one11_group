part of 'create_support_ticket_bloc.dart';

sealed class CreateSupportTicketEvent {}

final class CreateSupportTicketRequested extends CreateSupportTicketEvent {
  CreateSupportTicketRequested(this.input, {this.screenshot});
  final SupportTicketInput input;
  final SupportScreenshot? screenshot;
}

final class CreateSupportTicketReset extends CreateSupportTicketEvent {}
