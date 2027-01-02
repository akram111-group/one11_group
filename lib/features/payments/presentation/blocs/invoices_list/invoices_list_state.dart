part of 'invoices_list_bloc.dart';

sealed class InvoicesListState {
  const InvoicesListState([this.data]);

  final List<Invoice>? data;
  Failure? get failure => null;
}

final class InvoicesListInitial extends InvoicesListState {
  const InvoicesListInitial();
}

final class InvoicesListLoading extends InvoicesListState {
  const InvoicesListLoading([super.data]);
}

final class InvoicesListSuccessful extends InvoicesListState {
  const InvoicesListSuccessful(List<Invoice> super.data);
}

final class InvoicesListFailure extends InvoicesListState {
  const InvoicesListFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class InvoicesListEmpty extends InvoicesListSuccessful {
  const InvoicesListEmpty() : super(const []);
}
