import 'dart:typed_data';

enum SupportTopic { technicalIssue, application, payments, account, other }

enum SupportTicketStatus { open, inProgress, resolved }

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.reference,
    required this.topic,
    required this.message,
    required this.createdAt,
    required this.status,
  });
  final String id, reference, message;
  final SupportTopic topic;
  final DateTime createdAt;
  final SupportTicketStatus status;
}

class SupportTicketInput {
  const SupportTicketInput({required this.topic, required this.message});
  final SupportTopic topic;
  final String message;
}

class SupportScreenshot {
  SupportScreenshot({required this.name, required Uint8List bytes})
    : bytes = bytes.asUnmodifiableView();
  final String name;
  final Uint8List bytes;
}
