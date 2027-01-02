import 'package:dio/dio.dart';
import '../../../core/data/utils/network/interceptor/auth_interceptor.dart';

import 'inbox_item.dart';
export 'inbox_item.dart';

enum SetupStage {
  fetchFailed('fetch_failed'),
  noToken('no_token'),
  registerFailed('register_failed');

  const SetupStage(this.value);
  final String value;
}

class NotificationApi {
  NotificationApi(this._dio, this.platform);
  final Dio _dio;
  final String platform;
  static const _devices = 'chat/device-tokens';

  Options _options(int revision) => Options(
    followRedirects: false,
    sendTimeout: const Duration(seconds: 6),
    receiveTimeout: const Duration(seconds: 8),
    extra: {
      AuthInterceptor.requiresAuth: true,
      AuthInterceptor.expectedRevision: revision,
    },
  );

  Future<Map> _post(
    String action,
    int revision,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.post<dynamic>(
      '$_devices/$action',
      options: _options(revision),
      data: data,
    );
    final body = response.data;
    if (response.statusCode != 200 || body is! Map || body['success'] != true) {
      throw const FormatException('Unconfirmed device update');
    }
    return body;
  }

  Future<void> register(int revision, String deviceId, String token) async {
    if (token.isEmpty || token.length > 4096 || token.contains(RegExp(r'\s'))) {
      throw const FormatException('Invalid push token');
    }
    final body = await _post('register', revision, {
      'device_id': deviceId,
      'platform': platform,
      'push_provider': 'firebase',
      'fcm_token': token,
    });
    final data = body['data'];
    final device = data is Map ? data['device_token'] : null;
    if (device is! Map ||
        device['device_id'] != deviceId ||
        device['push_provider'] != 'firebase' ||
        device['platform'] != platform) {
      throw const FormatException('Unexpected device registration');
    }
  }

  Future<void> remove(int revision, String deviceId) async {
    await _post('remove', revision, {'device_id': deviceId});
  }

  // Never forward exception messages, credentials, or device identifiers.
  Future<void> diagnostic(int revision, SetupStage stage, {int? status}) async {
    await _post('diagnostic', revision, {
      'stage': stage.value,
      'platform': platform,
      if (status != null && status >= 0 && status <= 599) 'http_status': status,
    });
  }

  Map _body(Response<dynamic> response) {
    final body = response.data;
    if (response.statusCode != 200 ||
        body is! Map ||
        body['success'] == false ||
        body['error'] != null ||
        body['errors'] != null) {
      throw const FormatException('Invalid notification response');
    }
    return body;
  }

  Future<int> unreadCount(int revision) async {
    final body = _body(
      await _dio.get<dynamic>(
        'notifications/unread-count',
        options: _options(revision),
      ),
    );
    final count = body['unread_count'];
    if (count is! int || count < 0) {
      throw const FormatException('Invalid unread count');
    }
    return count;
  }

  Future<List<InboxItem>> latest(int revision, {required bool chat}) async =>
      (await page(revision, chat ? InboxFeed.chat : InboxFeed.latest)).items;

  Future<InboxPage> page(
    int revision,
    InboxFeed feed, {
    int page = 1,
    int? communityId,
    bool arabic = false,
  }) async {
    final path = switch (feed) {
      InboxFeed.latest => 'notifications',
      InboxFeed.grouped => 'notifications/grouped',
      InboxFeed.assigned => 'assigned-notifications',
      InboxFeed.community => 'user-community/notifications',
      InboxFeed.chat => 'chat/notifications',
    };
    if (page < 1 || (feed == InboxFeed.community && (communityId ?? 0) <= 0)) {
      throw const FormatException('Invalid inbox selection');
    }
    final body = _body(
      await _dio.get<dynamic>(
        path,
        queryParameters: {
          if (page > 1) 'page': page,
          if (feed == InboxFeed.community) 'social_community_id': communityId,
        },
        options: _options(revision),
      ),
    );
    Object? rows = body['data'];
    var more = body['has_more'] == true;
    if (feed == InboxFeed.community) {
      final group = rows is Map ? rows['community'] : null;
      final result = rows is Map ? rows['notifications'] : null;
      if (group is! Map ||
          group['id'] != communityId ||
          result is! Map ||
          result['current_page'] != page ||
          result['last_page'] is! int) {
        throw const FormatException('Unexpected community page');
      }
      more = (result['last_page'] as int) > page;
      rows = result['data'];
    }
    if (rows is! List) throw const FormatException('Invalid inbox page');
    final items = <InboxItem>[];
    for (final row in rows.whereType<Map>()) {
      if (feed == InboxFeed.grouped) {
        final children = row['notifications'];
        if (children is! List) {
          throw const FormatException('Invalid notification group');
        }
        final group = row['client_name'];
        for (final entry in children.whereType<Map>()) {
          items.add(
            InboxItem.parse(entry, feed, group: group is String ? group : null),
          );
        }
      } else {
        final item = InboxItem.parse(row, feed, arabic: arabic);
        if (feed == InboxFeed.community &&
            (item.communityId != communityId || row['is_active'] == false)) {
          continue;
        }
        items.add(item);
      }
    }
    return InboxPage(items, hasMore: more);
  }

  Future<void> markGeneralRead(int revision, String id) async {
    if (PushDestination.recordId(id) == null) {
      throw const FormatException('Invalid notification');
    }
    // This backend GET writes state. Only call after an explicit user action.
    final result = _body(
      await _dio.get<dynamic>(
        'notifications/mark-as-read',
        queryParameters: {'notification_id': id},
        options: _options(revision)..headers = {'Cache-Control': 'no-store'},
      ),
    );
    if (result['message'] is! String) {
      throw const FormatException('Unconfirmed read');
    }
  }

  Future<InboxItem> markRead(
    int revision,
    InboxFeed feed,
    InboxItem item, {
    bool arabic = false,
  }) async {
    if (!item.unread) return item;
    if (feed == InboxFeed.community) {
      return _communityAction(revision, item, 'read', arabic);
    }
    final id = PushDestination.recordId(item.id);
    if (id == null || feed == InboxFeed.chat) {
      throw const FormatException('Invalid notification');
    }
    if (feed == InboxFeed.assigned) {
      final result = _body(
        await _dio.post<dynamic>(
          'assigned-notifications/$id/read',
          options: _options(revision),
        ),
      );
      if (result['status'] != 'ok') {
        throw const FormatException('Unconfirmed read');
      }
    } else {
      await markGeneralRead(revision, id);
    }
    return item.asRead();
  }

  Future<InboxItem> toggleLike(
    int revision,
    InboxItem item, {
    bool arabic = false,
  }) => _communityAction(revision, item, 'like', arabic);

  Future<InboxItem> _communityAction(
    int revision,
    InboxItem item,
    String action,
    bool arabic,
  ) async {
    final id = PushDestination.number(item.id);
    if (id == null || item.communityId == null) {
      throw const FormatException('Invalid announcement');
    }
    final result = _body(
      await _dio.post<dynamic>(
        'user-community/notifications/$id/$action',
        options: _options(revision),
      ),
    );
    final data = result['data'];
    if (data is! Map ||
        data['liked_by_me'] is! bool ||
        data['read_by_me'] is! bool) {
      throw const FormatException('Invalid announcement response');
    }
    final updated = InboxItem.parse(data, InboxFeed.community, arabic: arabic);
    if (updated.id != id ||
        updated.communityId != item.communityId ||
        (action == 'read' && updated.unread)) {
      throw const FormatException('Unexpected announcement');
    }
    return updated;
  }
}
