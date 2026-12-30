import 'dart:typed_data';

enum SupportTopic { technicalIssue, application, payments, account, other }

extension SupportTopicWire on SupportTopic {
  String get wire => switch (this) {
    SupportTopic.technicalIssue => 'technical_issue',
    SupportTopic.application => 'my_application',
    SupportTopic.payments => 'payments',
    SupportTopic.account => 'account',
    SupportTopic.other => 'other',
  };
}

class SupportTicketPage {
  SupportTicketPage({
    required List<SupportTicket> tickets,
    required this.page,
    required this.lastPage,
    required this.total,
  }) : tickets = List.unmodifiable(tickets);
  final List<SupportTicket> tickets;
  final int page, lastPage, total;
  bool get hasMore => page < lastPage;
}

enum SupportTicketStatus { open, inProgress, resolved, closed, answered }

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.reference,
    required this.topic,
    required this.message,
    required this.createdAt,
    required this.status,
    this.hasScreenshot = false,
    this.screenshotName,
    this.screenshotBytes,
    this.authorName = '',
    this.avatar,
    this.hasNewReply = false,
    this.subject,
    this.staffNote,
    this.comments = const [],
  });
  final String id, reference, message;
  final bool hasScreenshot, hasNewReply;
  final String? screenshotName;
  final int? screenshotBytes;
  final String authorName;
  final Uri? avatar;
  String get displayReference =>
      int.tryParse(reference) != null ? 'T-$reference' : reference;
  final SupportTopic? topic;
  final DateTime? createdAt;
  final SupportTicketStatus status;
  final String? subject, staffNote;
  final List<SupportTicketComment> comments;

  // Comment order can differ between the list and the detail endpoint.
  SupportTicketComment? get latestReply {
    SupportTicketComment? latest;
    for (final comment in comments) {
      final lastDate = latest?.createdAt;
      if (lastDate == null || comment.createdAt?.isAfter(lastDate) == true) {
        latest = comment;
      }
    }
    return latest;
  }
}

class SupportTicketComment {
  const SupportTicketComment({
    required this.id,
    required this.message,
    this.author,
    this.mine = false,
    this.createdAt,
  });
  final String id, message;
  final String? author;
  final bool mine;
  final DateTime? createdAt;
}

class SupportTicketInput {
  const SupportTicketInput({required this.topic, required this.message});
  final SupportTopic topic;
  final String message;
  static const maxMessageLength = 10000;
}

class SupportScreenshot {
  SupportScreenshot({required this.name, required Uint8List bytes})
    : bytes = bytes.asUnmodifiableView();
  final String name;
  final Uint8List bytes;
  static const maxBytes = 5 * 1024 * 1024;
  String? get contentType {
    if (bytes.length > maxBytes) return null;
    return switch (bytes) {
      [0xff, 0xd8, 0xff, ...] => 'image/jpeg',
      [137, 80, 78, 71, 13, 10, 26, 10, ...] => 'image/png',
      [82, 73, 70, 70, _, _, _, _, 87, 69, 66, 80, ...] => 'image/webp',
      _ => null,
    };
  }
}
