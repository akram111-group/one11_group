import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/repositories/support_repository.dart';

@LazySingleton(as: SupportRepository)
class PendingSupportRepository implements SupportRepository {
  @override
  Future<Either<Failure, List<SupportTicket>>> getTickets() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
