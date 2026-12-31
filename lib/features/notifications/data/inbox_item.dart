enum InboxFeed { latest, chat, assigned, community, grouped }

enum NotificationTarget {
  latest,
  chat,
  assigned,
  community,
  application,
  applicationTasks,
  appointments,
  appointment,
}

/// Only typed identifiers cross the native notification boundary. Never retain
/// URLs, message text, or arbitrary routing arguments in a tap payload.
class PushDestination {
  const PushDestination._(
    this.target, [
    this.id,
    this.communityId,
    this.slug,
    this.generalId,
  ]);
  static const latest = PushDestination._(NotificationTarget.latest);
  static const chat = PushDestination._(NotificationTarget.chat);
  final NotificationTarget target;
  final String? id;
  final int? communityId;
  final String? slug;
  // A general alert has its own read receipt, independent of the record it opens.
  final String? generalId;

  static final _application = RegExp(
    r'^/portal/application-management/application/([1-9][0-9]{0,17})(/show-tasks)?$',
  );
  static final _slug = RegExp(r'^[a-zA-Z0-9_-]{1,100}$');

  static PushDestination _fromLink(Object? link) {
    // Backend links are relative web paths. Never navigate to a supplied URI.
    if (link is! String || link.length > 1024 || !link.startsWith('/')) {
      return latest;
    }
    final path = link
        .split(RegExp(r'[?#]'))
        .first
        .replaceFirst(RegExp(r'/$'), '');
    final application = _application.firstMatch(path);
    if (application != null) {
      return PushDestination._(
        application[2] != null
            ? NotificationTarget.applicationTasks
            : NotificationTarget.application,
        application[1],
      );
    }
    if (path == '/portal/appointment-management') {
      return const PushDestination._(NotificationTarget.appointments);
    }
    if (path == '/portal/assigned-notifications') {
      return const PushDestination._(NotificationTarget.assigned);
    }
    if (path == '/community') {
      return const PushDestination._(NotificationTarget.community);
    }
    if (path.startsWith('/community/')) {
      final slug = path.substring('/community/'.length);
      if (_slug.hasMatch(slug)) {
        return PushDestination._(
          NotificationTarget.community,
          null,
          null,
          slug,
        );
      }
    }
    // Includes the approval, HR and other portal-only screens.
    return latest;
  }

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
    if (data['scope'] == 'general') {
      final route = _fromLink(data['link']);
      final receipt = recordId(data['notification_id']);
      if (receipt == null) return route;
      return PushDestination._(
        route.target,
        route.id,
        null,
        route.slug,
        receipt,
      );
    }
    final type = data['type'];
    if (data.containsKey('conversation_id') ||
        data['contact_requests'] == '1' ||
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

  String get payload {
    final route = [
      target.name,
      if (id != null || communityId != null) id ?? '',
      if (communityId != null) communityId,
      if (slug != null) '@$slug',
    ].join(':');
    return generalId == null ? route : '$route|$generalId';
  }

  static PushDestination? decode(String? payload) {
    if (payload == null || payload.length > 160) return null;
    final fields = payload.split('|');
    final parts = fields.first.split(':');
    final id = parts.elementAtOrNull(1);
    final destination = switch (parts.first) {
      'chat' => chat,
      'latest' => fromData({'notification_id': id}),
      'appointment' => fromData({'appointment_id': id}),
      'applicationTasks' when number(id) != null => PushDestination._(
        NotificationTarget.applicationTasks,
        id,
      ),
      'appointments' => const PushDestination._(
        NotificationTarget.appointments,
      ),
      'application' => fromData({'application_id': id}),
      'assigned' => fromData({
        'type': 'assigned',
        'assigned_notification_id': id,
      }),
      'community'
          when id != null &&
              id.startsWith('@') &&
              _slug.hasMatch(id.substring(1)) =>
        PushDestination._(
          NotificationTarget.community,
          null,
          null,
          id.substring(1),
        ),
      'community' => fromData({
        'type': 'community',
        'community_notification_id': id,
        'social_community_id': parts.elementAtOrNull(2),
      }),
      _ => null,
    };
    if (destination == null || destination.payload != fields.first) return null;
    if (fields.length == 1) return destination;
    if (fields.length != 2 ||
        recordId(fields.last) == null ||
        destination == chat ||
        destination.communityId != null ||
        destination.target == NotificationTarget.appointment ||
        (id != null &&
            destination.slug == null &&
            destination.target != NotificationTarget.application &&
            destination.target != NotificationTarget.applicationTasks)) {
      return null;
    }
    return PushDestination._(
      destination.target,
      destination.id,
      null,
      destination.slug,
      fields.last,
    );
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
          // The list BLoC marks the row ID read. Never mark a nested ID again.
          destination: data.containsKey('link') || row.containsKey('link')
              ? PushDestination._fromLink(data['link'] ?? row['link'])
              : PushDestination.fromData({...data}..remove('notification_id')),
        );
    }
  }
}
