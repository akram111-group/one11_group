import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/invoice.dart';
import '../../../domain/repositories/payments_repository.dart';

part 'invoice_details_event.dart';
part 'invoice_details_state.dart';

@injectable
class InvoiceDetailsBloc
    extends Bloc<InvoiceDetailsEvent, InvoiceDetailsState> {
  InvoiceDetailsBloc({required this.paymentsRepository})
    : super(const InvoiceDetailsInitial()) {
    on<InvoiceDetailsFetchRequested>(_onFetchRequested);
  }

  final PaymentsRepository paymentsRepository;
  int _revision = 0;
  Future<void> _onFetchRequested(
    InvoiceDetailsFetchRequested event,
    Emitter<InvoiceDetailsState> emit,
  ) async {
    final revision = ++_revision;
    emit(InvoiceDetailsLoading(state.data));
    final result = await paymentsRepository.getInvoice(event.invoiceId);
    if (isClosed || emit.isDone || revision != _revision) return;
    result.fold(
      (failure) => emit(InvoiceDetailsFailure(failure, state.data)),
      (data) => emit(InvoiceDetailsSuccessful(data)),
    );
  }
}
