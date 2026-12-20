import 'dart:typed_data';
import 'dart:convert';
import 'package:dio/dio.dart';

/// Exercises generated profile/logout requests without opening a socket.
class LogoutHttpFixture implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  String visaNationality = 'IN';
  String communityNationality = 'United Arab Emirates';
  int activeCommunity = 3;
  String jobTitle = 'Engineer';
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    const allowed = {
      '/api/logout',
      '/api/profile',
      '/api/profile/nationality',
      '/api/user-community/nationalities',
      '/api/user-community/communities',
      '/api/user-community/join',
      '/api/user-files',
      '/api/user-files/delete',
      '/api/pin-reset',
    };
    if (!allowed.contains(options.uri.path)) {
      throw StateError('Unexpected native fixture request');
    }
    requests.add(options);
    if (options.uri.path == '/api/user-community/nationalities') {
      return ResponseBody.fromString(
        jsonEncode({
          'message': '',
          'data': [
            {
              'label': 'United Arab Emirates',
              'value': 'United Arab Emirates',
              'nationality': 'Emirati',
            },
            {'label': 'Canada', 'value': 'Canada', 'nationality': 'Canadian'},
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/user-community/communities') {
      final canada = options.queryParameters['nationality'] == 'Canada';
      return ResponseBody.fromString(
        jsonEncode({
          'message': '',
          'data': canada
              ? [
                  {'id': null, 'value': '__default__', 'en_name': 'Canada'},
                ]
              : [
                  {'id': 3, 'value': 3, 'en_name': 'UAE Community'},
                ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/user-community/join') {
      final fields = Map.fromEntries((options.data as FormData).fields);
      communityNationality = fields['nationality']!;
      activeCommunity = int.tryParse(fields['social_community_id'] ?? '') ?? 9;
      jobTitle = fields['job_title'] ?? '';
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'Community has been joined.',
          'data': {'id': 101, 'social_community_id': activeCommunity},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/profile/nationality') {
      visaNationality = (options.data as Map)['nationality'] as String;
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'Nationality saved.',
          'data': {'visa_nationality': visaNationality},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/user-files') {
      final correct =
          options.method == 'POST' && (options.data as Map)['pin'] == '0123';
      return ResponseBody.fromString(
        jsonEncode(
          correct
              ? [
                  {'id': 12, 'file': 'user-files/101/document.pdf'},
                ]
              : {'error': 'Invalid PIN'},
        ),
        correct ? 200 : 403,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/user-files/delete') {
      return ResponseBody.fromString(
        '{"message":"Deleted","files":[]}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.uri.path == '/api/pin-reset') {
      return ResponseBody.fromString(
        '{"message":"Verification email sent.","data":null}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      options.uri.path == '/api/profile'
          ? '{"message":"","data":{"id":101,"nationality":"$communityNationality","social_community_id":$activeCommunity,"job_title":"$jobTitle","visa_nationality":"$visaNationality","name":"Native","lastName":"Client","email":"native@example.com","mobile":"0501234567","areaCode":"971","pin":"configured-native-test","userUaePass":null}}'
          : '{"message":"Successfully logged out!","data":null}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
