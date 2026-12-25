import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/repositories/support_repository.dart';

@injectable
class SupportTicketsCubit extends RequestCubit<List<SupportTicket>> {
  SupportTicketsCubit(this._repository);
  final SupportRepository _repository;
  Future<void> load({bool refresh = false}) async {
    if (isClosed || state.status == RequestStatus.loading && !refresh) return;
    await run(_repository.getTickets);
  }
}

@injectable
class CreateSupportTicketCubit extends RequestCubit<SupportTicket> {
  CreateSupportTicketCubit(this._repository);
  final SupportRepository _repository;
  Future<void> submit(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.createTicket(input, screenshot: screenshot));
  }
}

@injectable
class SupportTicketDetailsCubit extends RequestCubit<SupportTicket> {
  SupportTicketDetailsCubit(this._repository);
  final SupportRepository _repository;
  Future<void> load(String reference) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.getTicket(reference));
  }
}
