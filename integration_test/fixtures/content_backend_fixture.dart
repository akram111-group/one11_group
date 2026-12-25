import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:one11_group/core/data/utils/configuration.dart';

class ContentFixtureConfiguration implements Configuration {
  @override
  String get baseUrl => 'https://content-fixture.invalid/api/';
}

class ContentFixtureAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Future<ResponseBody> Function(RequestOptions)? handler;
  int suggestionStatus = 201;
  Set<int> joinedCommunityIds = {};
  static Map<String, Object?> newsRow(int id) => {
    'id': id,
    'en_title': 'Live headline $id',
    'ar_title': 'عنوان الخبر $id',
    'en_content': '<h3>Overview</h3><p>Paragraph &amp; details.</p>',
    'ar_content': '<p>تفاصيل الخبر.</p>',
    'thumbnail': null,
    'publish_date': '2026-12-23',
    'status': 'active',
    'news_category_id': 17,
    'news_category': {'id': 17, 'name': 'Residency'},
  };
  static ResponseBody json(Object? value, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(value),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (handler != null) return handler!(options);
    if (options.path == 'submit-suggestion') {
      if (suggestionStatus == 422) {
        return json({
          'message': 'The email field must be a valid email address.',
          'errors': {
            'email': ['The email field must be a valid email address.'],
          },
        }, status: 422);
      }
      return json({
        'message': 'Suggestion submitted successfully',
        'data': {'id': 10},
      }, status: suggestionStatus);
    }
    if (options.path == 'user-community/browse') {
      return json({
        'data': {
          'joined_community_ids': joinedCommunityIds.toList(),
          'active_community_id': joinedCommunityIds.firstOrNull,
          'communities': [
            {
              'id': 3,
              'en_name': 'UAE Community',
              'ar_name': 'مجتمع الإمارات',
              'members_count': 12,
            },
          ],
          'message': null,
        },
      });
    }
    if (options.path == 'active-news') {
      return json({
        'data': [newsRow(1), newsRow(2)],
      });
    }
    if (options.path == 'news-categories-list') {
      return json({
        'data': [
          {'id': 17, 'name': 'Residency'},
        ],
      });
    }
    if (options.path == 'news/1' || options.path == 'news/2') {
      return json({'data': newsRow(int.parse(options.path.split('/').last))});
    }
    return json({'message': 'Not found'}, status: 404);
  }

  @override
  void close({bool force = false}) {}
}
