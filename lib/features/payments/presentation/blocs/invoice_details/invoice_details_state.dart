part of 'invoice_details_bloc.dart';

sealed class InvoiceDetailsState {
  const InvoiceDetailsState([this.data]);

  final Invoice? data;
  Failure? get failure => null;
}

final class InvoiceDetailsInitial extends InvoiceDetailsState {
  const InvoiceDetailsInitial();
}

final class InvoiceDetailsLoading extends InvoiceDetailsState {
  const InvoiceDetailsLoading([super.data]);
}

final class InvoiceDetailsSuccessful extends InvoiceDetailsState {
  const InvoiceDetailsSuccessful(Invoice super.data);
}

final class InvoiceDetailsFailure extends InvoiceDetailsState {
  const InvoiceDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
