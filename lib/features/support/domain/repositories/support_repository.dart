import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/support_ticket.dart';

abstract interface class SupportRepository {
  bool get supportsAttachments;
  Future<Either<Failure, List<SupportTicket>>> getTickets();
  Future<Either<Failure, SupportTicket>> getTicket(String reference);
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  });
}
