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
    this.unreadCount = 0,
    this.lastMessage,
    this.initialAttachment,
    this._canReply,
    this.subject,
    this.staffNote,
    this.comments = const [],
  });
  final bool? _canReply;
  bool get canReply =>
      status != SupportTicketStatus.closed && (_canReply ?? true);
  final int unreadCount;
  final SupportTicketComment? lastMessage;
  final SupportAttachment? initialAttachment;

  SupportTicket updated({
    SupportTicketStatus? status,
    bool? canReply,
    bool read = false,
    SupportTicketComment? reply,
  }) => SupportTicket(
    id: id,
    reference: reference,
    topic: topic,
    message: message,
    createdAt: createdAt,
    subject: subject,
    authorName: authorName,
    avatar: avatar,
    status: status ?? this.status,
    canReply: canReply ?? _canReply,
    hasScreenshot: hasScreenshot,
    screenshotName: screenshotName,
    screenshotBytes: screenshotBytes,
    initialAttachment: initialAttachment,
    staffNote: staffNote,
    hasNewReply: !read && hasNewReply,
    unreadCount: read ? 0 : unreadCount,
    lastMessage: reply ?? lastMessage,
    comments: reply == null || comments.any((c) => c.id == reply.id)
        ? comments
        : List.unmodifiable([...comments, reply]),
  );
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
    if (lastMessage != null) return lastMessage;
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
    this.attachment,
    this.createdAt,
  });
  final String id, message;
  final String? author;
  final bool mine;
  final SupportAttachment? attachment;
  final DateTime? createdAt;
}

class SupportTicketInput {
  const SupportTicketInput({
    required this.topic,
    required this.message,
    this.subject = '',
  });
  final String subject;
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

/// The download route is derived from the ticket and message IDs, never an external URL.
class SupportAttachment {
  const SupportAttachment({
    required this.messageId,
    required this.name,
    required this.mimeType,
    required this.size,
  });
  final String messageId, name, mimeType;
  final int size;

  static bool safeName(String name) =>
      name.trim().isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains(RegExp(r'[\\/:"\x00-\x1f\u202a-\u202e\u2066-\u2069]'));
}

class SupportReplyFile {
  SupportReplyFile(this.name, Uint8List bytes)
    : bytes = bytes.asUnmodifiableView();
  final String name;
  final Uint8List bytes;
  static const extensions = ['jpg', 'jpeg', 'png', 'webp', 'pdf'];
  static const maxBytes = SupportScreenshot.maxBytes;
  String? get contentType {
    if (!SupportAttachment.safeName(name) ||
        bytes.isEmpty ||
        bytes.length > maxBytes) {
      return null;
    }
    final type = switch (bytes) {
      [37, 80, 68, 70, 45, ...] => 'application/pdf',
      _ => SupportScreenshot(name: name, bytes: bytes).contentType,
    };
    final extension = name.toLowerCase().split('.').last;
    return extensions.contains(extension) &&
            type?.split('/').last == (extension == 'jpg' ? 'jpeg' : extension)
        ? type
        : null;
  }
}
