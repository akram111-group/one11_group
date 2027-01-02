part of 'support_tickets_bloc.dart';

sealed class SupportTicketsState {
  const SupportTicketsState([this.page]);
  final SupportTicketPage? page;
  List<SupportTicket>? get data => page?.tickets;
}

final class SupportTicketsInitial extends SupportTicketsState {
  const SupportTicketsInitial();
}

final class SupportTicketsLoading extends SupportTicketsState {
  const SupportTicketsLoading([super.page]);
}

final class SupportTicketsSuccessful extends SupportTicketsState {
  const SupportTicketsSuccessful(SupportTicketPage super.page);
}

final class SupportTicketsLoadingMore extends SupportTicketsSuccessful {
  const SupportTicketsLoadingMore(super.page);
}

final class SupportTicketsMoreFailure extends SupportTicketsSuccessful {
  const SupportTicketsMoreFailure(super.page, this.failure);
  final Failure failure;
}

final class SupportTicketsFailure extends SupportTicketsState {
  const SupportTicketsFailure(this.failure, [super.page]);
  final Failure failure;
}
