import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/invoice.dart';
import '../../../domain/repositories/payments_repository.dart';

part 'invoices_list_event.dart';
part 'invoices_list_state.dart';

@injectable
class InvoicesListBloc extends Bloc<InvoicesListEvent, InvoicesListState> {
  InvoicesListBloc({required this.paymentsRepository})
    : super(const InvoicesListInitial()) {
    on<InvoicesListFetchRequested>(_onFetchRequested);
  }

  final PaymentsRepository paymentsRepository;
  int _revision = 0;
  Future<void> _onFetchRequested(
    InvoicesListFetchRequested event,
    Emitter<InvoicesListState> emit,
  ) async {
    final revision = ++_revision;
    emit(InvoicesListLoading(state.data));
    final result = await paymentsRepository.getInvoices(
      applicationId: event.applicationId,
    );
    if (isClosed || emit.isDone || revision != _revision) return;
    result.fold(
      (failure) => emit(InvoicesListFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty ? const InvoicesListEmpty() : InvoicesListSuccessful(data),
      ),
    );
  }
}
