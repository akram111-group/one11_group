import 'dart:typed_data';

enum SupportTopic { technicalIssue, application, payments, account, other }

extension SupportTopicWire on SupportTopic {
  String get label => switch (this) {
    SupportTopic.technicalIssue => 'Technical issue',
    SupportTopic.application => 'My application',
    SupportTopic.payments => 'Payments',
    SupportTopic.account => 'Account',
    SupportTopic.other => 'Other',
  };
  String get messagePrefix => '[Topic: $label]\n';
}

enum SupportTicketStatus { open, inProgress, resolved }

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.reference,
    required this.topic,
    required this.message,
    required this.createdAt,
    required this.status,
    this.subject,
    this.staffNote,
    this.comments = const [],
  });
  final String id, reference, message;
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
    this.createdAt,
  });
  final String id, message;
  final String? author;
  final DateTime? createdAt;
}

class SupportTicketInput {
  const SupportTicketInput({required this.topic, required this.message});
  final SupportTopic topic;
  final String message;
  // Reserve room for the UI topic in the API's single message field (max 5000).
  static const maxMessageLength = 4960;
  String get requestMessage => '${topic.messagePrefix}${message.trim()}';
}

class SupportScreenshot {
  SupportScreenshot({required this.name, required Uint8List bytes})
    : bytes = bytes.asUnmodifiableView();
  final String name;
  final Uint8List bytes;
}
