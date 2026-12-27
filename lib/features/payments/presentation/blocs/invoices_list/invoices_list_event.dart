part of 'invoices_list_bloc.dart';

sealed class InvoicesListEvent {
  const InvoicesListEvent();
}

final class InvoicesListFetchRequested extends InvoicesListEvent {
  const InvoicesListFetchRequested({this.applicationId});
  final String? applicationId;
}
