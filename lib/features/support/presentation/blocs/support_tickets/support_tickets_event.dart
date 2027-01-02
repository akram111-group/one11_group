part of 'support_tickets_bloc.dart';

sealed class SupportTicketsEvent {}

final class SupportTicketsRequested extends SupportTicketsEvent {
  SupportTicketsRequested({this.refresh = false});
  final bool refresh;
}

final class SupportTicketsReset extends SupportTicketsEvent {}

final class SupportTicketsMoreRequested extends SupportTicketsEvent {}
