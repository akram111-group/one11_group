part of 'create_support_ticket_bloc.dart';

sealed class CreateSupportTicketState {
  const CreateSupportTicketState([this.data]);

  final SupportTicket? data;
  Failure? get failure => null;
}

final class CreateSupportTicketInitial extends CreateSupportTicketState {
  const CreateSupportTicketInitial();
}

final class CreateSupportTicketLoading extends CreateSupportTicketState {
  const CreateSupportTicketLoading([super.data]);
}

final class CreateSupportTicketSuccessful extends CreateSupportTicketState {
  const CreateSupportTicketSuccessful(SupportTicket super.data);
}

final class CreateSupportTicketFailure extends CreateSupportTicketState {
  const CreateSupportTicketFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
