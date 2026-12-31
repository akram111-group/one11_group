import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/support_ticket.dart';

abstract interface class SupportRepository {
  bool get supportsAttachments;
  Future<Either<Failure, SupportTicketPage>> getTickets({int page = 1});
  Future<Either<Failure, SupportScreenshot>> getScreenshot(String id);
  Future<Either<Failure, SupportTicket>> getTicket(String reference);
  Future<Either<Failure, SupportTicket>> reply(
    SupportTicket ticket,
    String body, {
    SupportReplyFile? attachment,
  });
  Future<Either<Failure, bool>> markRead(String id);
  Future<Either<Failure, Uint8List>> attachment(
    String id,
    SupportAttachment file,
  );
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  });
}
