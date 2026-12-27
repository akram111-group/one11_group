part of 'support_tickets_bloc.dart';

sealed class SupportTicketsState {
  const SupportTicketsState([this.data]);

  final List<SupportTicket>? data;
  Failure? get failure => null;
}

final class SupportTicketsInitial extends SupportTicketsState {
  const SupportTicketsInitial();
}

final class SupportTicketsLoading extends SupportTicketsState {
  const SupportTicketsLoading([super.data]);
}

final class SupportTicketsSuccessful extends SupportTicketsState {
  const SupportTicketsSuccessful(List<SupportTicket> super.data);
}

final class SupportTicketsFailure extends SupportTicketsState {
  const SupportTicketsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class SupportTicketsEmpty extends SupportTicketsSuccessful {
  const SupportTicketsEmpty() : super(const []);
}
