import '../../domain/entities/support_ticket.dart';

/// Whitelist display fields; never retain nested raw User/OTP/token payloads.
abstract final class SupportTicketModel {
  static final numberPattern = RegExp(r'^CT-\d{8}-[A-Za-z0-9]{6}$');

  static String _text(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      throw const FormatException('Invalid ticket text');
    }
    return value;
  }

  static String? _optionalText(Object? value) {
    if (value == null || (value is String && value.trim().isEmpty)) return null;
    return _text(value).trim();
  }

  static String id(Object? value) {
    if (value is! int || value <= 0) {
      throw const FormatException('Invalid ticket ID');
    }
    return value.toString();
  }

  static DateTime? _date(Object? value) {
    if (value == null) return null;
    if (value is! String || DateTime.tryParse(value) == null) {
      throw const FormatException('Invalid ticket date');
    }
    // Laravel serializes ISO UTC dates; absent dates remain absent.
    return DateTime.parse(value);
  }

  static List<SupportTicketComment> comments(Object? value, String ticketId) {
    if (value is! List) throw const FormatException('Invalid comments');
    final result = <SupportTicketComment>[];
    final ids = <String>{};
    for (final raw in value) {
      if (raw is! Map || id(raw['contact_us_ticket_id']) != ticketId) {
        throw const FormatException('Invalid comment ticket');
      }
      final commentId = id(raw['id']);
      if (!ids.add(commentId)) throw const FormatException('Duplicate comment');
      final user = raw['user'];
      final author = user is Map && user['name'] is String
          ? (user['name'] as String).trim()
          : null;
      result.add(
        SupportTicketComment(
          id: commentId,
          message: _text(raw['comment']),
          author: author?.isEmpty == true ? null : author,
          createdAt: _date(raw['created_at']),
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static SupportTicket ticket(Object? raw, {Object? commentData}) {
    if (raw is! Map) throw const FormatException('Invalid ticket');
    final ticketId = id(raw['id']);
    final reference = _text(raw['ticket_number']);
    if (!numberPattern.hasMatch(reference)) {
      throw const FormatException('Invalid ticket number');
    }
    final status = switch (raw['status']) {
      'open' => SupportTicketStatus.open,
      'in progress' => SupportTicketStatus.inProgress,
      'resolved' => SupportTicketStatus.resolved,
      _ => throw const FormatException('Invalid ticket status'),
    };
    var message = _text(raw['message']);
    SupportTopic? topic;
    for (final candidate in SupportTopic.values) {
      if (message.startsWith(candidate.messagePrefix)) {
        topic = candidate;
        message = message.substring(candidate.messagePrefix.length);
        break;
      }
    }
    return SupportTicket(
      id: ticketId,
      reference: reference,
      topic: topic,
      message: message,
      createdAt: _date(raw['created_at']),
      status: status,
      subject: _optionalText(raw['subject']),
      staffNote: _optionalText(raw['comment']),
      comments: comments(commentData ?? raw['comments'] ?? const [], ticketId),
    );
  }
}
