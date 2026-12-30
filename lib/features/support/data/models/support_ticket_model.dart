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
    final status = switch (data['status']) {
      'open' => SupportTicketStatus.open,
      'in_progress' => SupportTicketStatus.inProgress,
      'resolved' => SupportTicketStatus.resolved,
      'closed' => SupportTicketStatus.closed,
      _ => throw const FormatException('Invalid ticket status'),
    };
    final topic = SupportTopic.values
        .where((v) => v.wire == data['topic'])
        .firstOrNull;
    if (topic == null) throw const FormatException('Invalid ticket topic');
    return SupportTicket(
      id: id,
      reference: id,
      topic: topic,
      message: requiredText(data['body']),
      createdAt: data['created_at'] == null
          ? null
          : DateTime.parse(requiredText(data['created_at'])),
      status: status,
      hasScreenshot: data['has_screenshot'] == true,
      screenshotName: data['has_screenshot'] == true
          ? stringField(data['screenshot_name']).split(RegExp(r'[\\/]')).last
          : null,
      authorName: authorName,
      avatar: avatar,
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
