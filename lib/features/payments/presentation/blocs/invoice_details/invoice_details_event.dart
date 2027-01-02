part of 'invoice_details_bloc.dart';

sealed class InvoiceDetailsEvent {
  const InvoiceDetailsEvent();
}

final class InvoiceDetailsFetchRequested extends InvoiceDetailsEvent {
  const InvoiceDetailsFetchRequested({required this.invoiceId});
  final String invoiceId;
}
