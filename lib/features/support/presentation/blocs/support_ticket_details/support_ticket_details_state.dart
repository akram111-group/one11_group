part of 'support_ticket_details_bloc.dart';

sealed class SupportTicketDetailsState {
  const SupportTicketDetailsState([this.data]);

  final SupportTicket? data;
  Failure? get failure => null;
}

final class SupportTicketDetailsInitial extends SupportTicketDetailsState {
  const SupportTicketDetailsInitial();
}

final class SupportTicketDetailsLoading extends SupportTicketDetailsState {
  const SupportTicketDetailsLoading([super.data]);
}

final class SupportTicketDetailsSuccessful extends SupportTicketDetailsState {
  const SupportTicketDetailsSuccessful(SupportTicket super.data);
}

final class SupportTicketDetailsFailure extends SupportTicketDetailsState {
  const SupportTicketDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
