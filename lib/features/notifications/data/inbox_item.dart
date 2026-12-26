enum InboxFeed { latest, chat, assigned, community, grouped }

enum NotificationTarget {
  latest,
  chat,
  assigned,
  community,
  application,
  appointment,
}

/// Only typed identifiers cross the native notification boundary. Never retain
/// URLs, message text, or arbitrary routing arguments in a tap payload.
class PushDestination {
  const PushDestination._(this.target, [this.id, this.communityId]);
  static const latest = PushDestination._(NotificationTarget.latest);
  static const chat = PushDestination._(NotificationTarget.chat);
  final NotificationTarget target;
  final String? id;
  final int? communityId;

  static String? number(Object? value) {
    final s = value.toString();
    return RegExp(r'^[1-9][0-9]{0,17}$').hasMatch(s) ? s : null;
  }

  static String? recordId(Object? value) {
    final s = value.toString();
    return RegExp(
          r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
        ).hasMatch(s)
        ? s
        : null;
  }

  static PushDestination fromData(Map data) {
    final type = data['type'];
    if (data.containsKey('conversation_id') ||
        type == 'chat' ||
        type == 'message') {
      return chat;
    }
    final appointment = number(data['appointment_id']);
    if (appointment != null) {
      return PushDestination._(NotificationTarget.appointment, appointment);
    }
    final application = number(data['application_id']);
    if (application != null) {
      return PushDestination._(NotificationTarget.application, application);
    }
    final announcement = number(data['community_notification_id']);
    if (announcement != null ||
        type == 'community' ||
        type == 'community_notification') {
      return PushDestination._(
        NotificationTarget.community,
        announcement ?? number(data['notification_id']),
        int.tryParse(number(data['social_community_id']) ?? ''),
      );
    }
    final assigned = recordId(data['assigned_notification_id']);
    if (assigned != null ||
        type == 'assigned' ||
        type == 'assigned_notification') {
      return PushDestination._(
        NotificationTarget.assigned,
        assigned ?? recordId(data['notification_id']),
      );
    }
    final notice = recordId(data['notification_id']);
    return notice == null
        ? latest
        : PushDestination._(NotificationTarget.latest, notice);
  }

  String get payload => [
    target.name,
    if (id != null || communityId != null) id ?? '',
    if (communityId != null) communityId,
  ].join(':');

  static PushDestination? decode(String? payload) {
    if (payload == null || payload.length > 96) return null;
    final parts = payload.split(':');
    final id = parts.elementAtOrNull(1);
    final destination = switch (parts.first) {
      'chat' => chat,
      'latest' => fromData({'notification_id': id}),
      'appointment' => fromData({'appointment_id': id}),
      'application' => fromData({'application_id': id}),
      'assigned' => fromData({
        'type': 'assigned',
        'assigned_notification_id': id,
      }),
      'community' => fromData({
        'type': 'community',
        'community_notification_id': id,
        'social_community_id': parts.elementAtOrNull(2),
      }),
      _ => null,
    };
    return destination?.payload == payload ? destination : null;
  }
}

class InboxPage {
  const InboxPage(this.items, {this.hasMore = false});
  final List<InboxItem> items;
  final bool hasMore;
}

class InboxItem {
  const InboxItem(
    this.text,
    this.createdAt,
    this.unread, {
    this.id,
    this.title = '',
    this.group,
    this.communityId,
    this.likes = 0,
    this.liked = false,
    this.destination = PushDestination.latest,
  });
  final String text, title;
  final String? id, group;
  final int? communityId;
  final DateTime? createdAt;
  final bool unread, liked;
  final int likes;
  final PushDestination destination;

  InboxItem asRead() => InboxItem(
    text,
    createdAt,
    false,
    id: id,
    title: title,
    group: group,
    communityId: communityId,
    liked: liked,
    likes: likes,
    destination: destination,
  );

  static String _text(Object? value) => value is String ? value.trim() : '';

  factory InboxItem.parse(
    Map row,
    InboxFeed feed, {
    String? group,
    bool arabic = false,
  }) {
    final date = DateTime.tryParse(
      _text(row['created_at'] ?? row['date']),
    )?.toLocal();
    final id = feed == InboxFeed.community
        ? PushDestination.number(row['id'])
        : PushDestination.recordId(row['id']);
    final unread = row['read_at'] == null;
    switch (feed) {
      case InboxFeed.chat:
        return InboxItem(
          [
            row['conversation_title'],
            row['actor_name'],
          ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · '),
          date,
          unread,
        );
      case InboxFeed.community:
        String localized(String field) {
          final ar = _text(row['${field}_ar']), en = _text(row['${field}_en']);
          return (arabic && ar.isNotEmpty) || en.isEmpty ? ar : en;
        }
        final likes = row['likes_count'];
        return InboxItem(
          localized('description'),
          date,
          row['read_by_me'] != true,
          title: localized('title'),
          id: id,
          communityId: int.tryParse(
            PushDestination.number(row['social_community_id']) ?? '',
          ),
          likes: likes is int && likes >= 0 ? likes : 0,
          liked: row['liked_by_me'] == true,
        );
      case InboxFeed.assigned:
        final note = _text(row['note']);
        return InboxItem(
          note.isEmpty ? _text(row['message']) : note,
          date,
          unread,
          id: id,
          title: _text(row['title']),
        );
      case InboxFeed.latest:
      case InboxFeed.grouped:
        final data = row['data'] is Map ? row['data'] as Map : const {};
        return InboxItem(
          _text(data['message']),
          date,
          unread,
          id: id,
          title: _text(data['title']),
          group: group,
          destination: PushDestination.fromData(
            {...data}..remove('notification_id'),
          ),
        );
    }
  }
}
