import '../../../../core/data/utils/api_fields.dart';
import '../../domain/entities/support_ticket.dart';

/// Only the signed-in user's mobile tickets can reach the inbox.
abstract final class SupportTicketModel {
  static final numberPattern = RegExp(r'^[1-9][0-9]*$');

  static SupportTicket ticket(
    Object? value, {
    required int owner,
    String authorName = '',
    Uri? avatar,
  }) {
    final data = row(value);
    final id = positiveId(data['id']).toString();
    if (data['user_id'] != owner ||
        data['source'] != 'mobile' ||
        data['deleted_at'] != null) {
      throw const FormatException('Unexpected ticket owner or source');
    }
    final status = statusOf(data);
    final original = requiredText(data['body']);
    final messages = rows(
      data['messages'] ?? const [],
    ).map((m) => message(m, id)).toList();
    // The thread includes the opening post, rendered separately with the screenshot.
    final first = messages.firstOrNull;
    final opening = first != null && first.mine && first.message == original
        ? first
        : null;
    final attachment = opening?.attachment;
    final unread = int.tryParse(data['unread_count'].toString()) ?? 0;
    final topic = SupportTopic.values
        .where((v) => v.wire == data['topic'])
        .firstOrNull;
    if (topic == null) throw const FormatException('Invalid ticket topic');
    return SupportTicket(
      id: id,
      reference: id,
      topic: topic,
      message: original,
      subject: _text(data['subject']),
      hasNewReply: data['has_new_reply'] == true || unread > 0,
      unreadCount: unread,
      canReply: data['can_reply'] as bool?,
      lastMessage: data['last_message'] == null
          ? null
          : message(row(data['last_message']), id, summary: true),
      initialAttachment: attachment,
      comments: List.unmodifiable(messages.skip(opening == null ? 0 : 1)),
      screenshotBytes: attachment?.size,
      createdAt: data['created_at'] == null
          ? null
          : DateTime.parse(requiredText(data['created_at'])),
      status: status,
      hasScreenshot: data['has_screenshot'] == true,
      screenshotName: data['has_screenshot'] == true
          ? attachment?.name ??
                stringField(
                  data['screenshot_name'],
                ).split(RegExp(r'[\\/]')).last
          : null,
      authorName: authorName,
      avatar: avatar,
    );
  }

  static String? _text(Object? value) =>
      stringField(value).isEmpty ? null : stringField(value);

  static SupportTicketStatus statusOf(ApiRow data) {
    if (data['status'] == 'closed') return SupportTicketStatus.closed;
    return switch (data['status_label'] ?? data['status']) {
      'open' => SupportTicketStatus.open,
      'answered' => SupportTicketStatus.answered,
      'closed' => SupportTicketStatus.closed,
      'in_progress' => SupportTicketStatus.inProgress,
      'resolved' => SupportTicketStatus.resolved,
      _ => throw const FormatException('Invalid ticket status'),
    };
  }

  static SupportTicketComment message(
    ApiRow data,
    String ticketId, {
    bool summary = false,
  }) {
    if (data['ticket_id'] != null && data['ticket_id'].toString() != ticketId) {
      throw const FormatException('Unexpected message ticket');
    }
    final id = summary && data['id'] == null
        ? ''
        : positiveId(data['id']).toString();
    final mine = switch (data['sender_type']) {
      'client' => true,
      'support' => false,
      _ => throw const FormatException('Unknown sender'),
    };
    SupportAttachment? attachment;
    if (data['attachment'] != null) {
      final file = row(data['attachment']);
      final name = requiredText(file['name']).split(RegExp(r'[\\/]')).last;
      if (!SupportAttachment.safeName(name)) {
        throw const FormatException('Invalid attachment name');
      }
      attachment = SupportAttachment(
        messageId: id,
        name: name,
        mimeType: requiredText(file['mime_type']),
        size: positiveId(file['size']),
      );
    }
    return SupportTicketComment(
      id: id,
      mine: mine,
      author: _text(data['sender_name']),
      createdAt: data['created_at'] == null
          ? null
          : DateTime.parse(requiredText(data['created_at'])),
      message: attachment == null
          ? requiredText(data['body'])
          : stringField(data['body']),
      attachment: attachment,
    );
  }

  static SupportTicketPage page(
    ApiRow data, {
    required int owner,
    required int requested,
  }) {
    final tickets = rows(
      data['data'],
    ).map((r) => ticket(r, owner: owner)).toList();
    final page = positiveId(data['current_page']);
    final last = positiveId(data['last_page']);
    final total = data['total'];
    if (page != requested ||
        last < page ||
        total is! int ||
        total < tickets.length ||
        (page < last && tickets.isEmpty) ||
        tickets.map((t) => t.id).toSet().length != tickets.length) {
      throw const FormatException('Invalid ticket page');
    }
    return SupportTicketPage(
      tickets: tickets,
      page: page,
      lastPage: last,
      total: total,
    );
  }
}
