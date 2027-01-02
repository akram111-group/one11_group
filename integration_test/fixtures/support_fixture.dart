import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/injection.dart';

/// In-memory tickets for explicit UI tests. No external support requests are sent.
class SupportFixture implements SupportRepository {
  @override
  bool get supportsAttachments => true;
  @override
  Future<Either<Failure, SupportTicket>> getTicket(String reference) async =>
      loadFailure != null
      ? Left(loadFailure!)
      : Right(tickets.firstWhere((t) => t.reference == reference));
  List<SupportTicket> tickets = List.generate(
    3,
    (i) => SupportTicket(
      id: '${i + 1}',
      reference: 'SUP-00${i + 1}',
      topic: SupportTopic.technicalIssue,
      message: 'Please help me upload my document.',
      createdAt: DateTime.utc(2026, 12, 10 + i),
      status: SupportTicketStatus.values[i],
    ),
  );
  Failure? loadFailure, submitFailure;
  int loads = 0, submissions = 0;
  int replies = 0, reads = 0;
  Failure? replyFailure;
  SupportReplyFile? lastFile;
  @override
  Future<Either<Failure, bool>> markRead(String id) async {
    reads++;
    tickets = [
      for (final ticket in tickets)
        ticket.id == id ? ticket.updated(read: true) : ticket,
    ];
    return const Right(true);
  }

  @override
  Future<Either<Failure, Uint8List>> attachment(
    String id,
    SupportAttachment file,
  ) async => const Left(CacheFailure());
  @override
  Future<Either<Failure, SupportTicket>> reply(
    SupportTicket ticket,
    String body, {
    SupportReplyFile? attachment,
  }) async {
    replies++;
    lastFile = attachment;
    if (replyFailure != null) return Left(replyFailure!);
    final updated = ticket.updated(
      status: SupportTicketStatus.open,
      reply: SupportTicketComment(
        id: 'reply-$replies',
        message: body,
        attachment: attachment == null
            ? null
            : SupportAttachment(
                messageId: 'reply-$replies',
                name: attachment.name,
                mimeType: attachment.contentType!,
                size: attachment.bytes.length,
              ),
        mine: true,
        createdAt: DateTime.now(),
      ),
    );
    tickets = [updated, ...tickets.where((item) => item.id != ticket.id)];
    return Right(updated);
  }

  SupportTicketInput? last;
  SupportScreenshot? lastScreenshot;
  @override
  Future<Either<Failure, SupportScreenshot>> getScreenshot(String id) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.invalidData));

  @override
  Future<Either<Failure, SupportTicketPage>> getTickets({int page = 1}) async {
    loads++;
    return loadFailure == null
        ? Right(
            SupportTicketPage(
              tickets: tickets,
              page: page,
              lastPage: 1,
              total: tickets.length,
            ),
          )
        : Left(loadFailure!);
  }

  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) async {
    submissions++;
    last = input;
    lastScreenshot = screenshot;
    if (submitFailure != null) return Left(submitFailure!);
    final ticket = SupportTicket(
      id: 'new-$submissions',
      reference: 'SUP-NEW-$submissions',
      topic: input.topic,
      message: input.message,
      subject: input.subject.isEmpty ? null : input.subject,
      createdAt: DateTime.utc(2026, 12, 13),
      status: SupportTicketStatus.open,
    );
    tickets = [ticket, ...tickets];
    return Right(ticket);
  }

  static Future<SupportFixture> install() async {
    await getIt.unregister<SupportRepository>();
    final fixture = SupportFixture();
    getIt.registerSingleton<SupportRepository>(fixture);
    return fixture;
  }
}
