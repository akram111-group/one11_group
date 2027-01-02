import 'dart:async';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/community/domain/entities/community_overview.dart';
import 'package:one11_group/features/community/domain/repositories/community_browse_repository.dart';
import 'package:one11_group/features/notifications/presentation/notification_inbox.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/presentation/widgets/account_settings_row.dart';
import 'package:one11_group/features/notifications/presentation/push_host.dart';
import 'package:one11_group/features/notifications/presentation/push_alerts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:one11_group/injection.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../integration_test/fixtures/account_fixture.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/applications/data/repositories/design_applications_repository.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/applications/presentation/screens/application_detail_screen.dart';
import 'helpers/auth_harness.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/utils/notifications/firebase_messaging_service.dart';
import 'package:one11_group/features/notifications/data/notification_api.dart';
import 'package:one11_group/features/notifications/presentation/blocs/notifications_list/notifications_list_bloc.dart';
import 'package:one11_group/features/notifications/presentation/blocs/push/push_bloc.dart';

class _Applications extends DesignApplicationsRepository {
  @override
  Future<Either<Failure, ApplicationRecord>> getApplication(
    String id, {
    String? familyRoot,
  }) async {
    if (id != '42') return super.getApplication(id, familyRoot: familyRoot);
    return Right(
      ApplicationRecord(
        id: id,
        title: 'Test application',
        arabicTitle: '',
        status: ApplicationStatus.inProgress,
        owner: DesignApplicationsRepository.ahmed,
        submitted: DateTime.utc(2026, 1, 1),
        type: '',
        arabicType: '',
        note: '',
        arabicNote: '',
        stages: const [
          ApplicationStage(
            'Review',
            '',
            ApplicationStageState.released,
            tasks: [
              ApplicationTask(
                stageId: 1,
                id: 1,
                title: 'Confirm address',
                arabicTitle: '',
                review: TaskReview.submitted,
                upload: false,
              ),
              ApplicationTask(
                stageId: 1,
                id: 2,
                title: 'Attach photo',
                arabicTitle: '',
                review: TaskReview.pending,
                upload: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Calendar extends AppointmentsFixture {
  int details = 0;
  @override
  Future<Either<Failure, List<Appointment>>> getList({
    bool refresh = false,
  }) async => Right([
    Appointment(
      id: '45',
      title: 'Appointment from calendar',
      arabicTitle: '',
      startsAtUtc: DateTime.utc(2026, 5, 1),
      utcOffsetMinutes: 240,
    ),
  ]);
  @override
  Future<Either<Failure, Appointment>> getDetails(Appointment event) async {
    details++;
    return Right(event);
  }
}

class _Membership implements CommunityBrowseRepository {
  @override
  Future<Either<Failure, CommunityOverview>> getOverview() async => Right(
    CommunityOverview(
      communities: const [
        BrowsableCommunity(
          id: 3,
          name: 'Member group',
          slug: 'investors-club',
          arabicName: 'المجموعة',
          membersCount: 4,
        ),
        BrowsableCommunity(
          id: 4,
          name: 'Private group',
          slug: 'private',
          arabicName: '',
          membersCount: 7,
        ),
      ],
      joinedIds: {3},
      activeId: 3,
    ),
  );
}

class _Settings extends Fake implements NotificationSettings {
  _Settings(this.authorizationStatus);
  @override
  final AuthorizationStatus authorizationStatus;
}

class _Alerts extends Fake implements PushAlerts {
  final shown = <PushAlert>[];
  late void Function(PushDestination) open;
  @override
  Future<void> initialize(void Function(PushDestination) onOpen) async {
    open = onOpen;
  }

  @override
  Future<void> show(PushAlert alert) async {
    shown.add(alert);
  }
}

class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  NotificationDetails? details;
  String? tap;
  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    details = notificationDetails;
    tap = payload;
  }
}

class _Messaging extends Fake implements FirebaseMessagingService {
  AuthorizationStatus status = AuthorizationStatus.authorized;
  AuthorizationStatus? permissionResponse;
  final refresh = StreamController<String>.broadcast();
  final foreground = StreamController<RemoteMessage>.broadcast();
  final opened = StreamController<RemoteMessage>.broadcast();
  @override
  Stream<RemoteMessage> get foregroundMessages => foreground.stream;
  @override
  Stream<RemoteMessage> get openedMessages => opened.stream;
  Completer<RemoteMessage?>? launch;
  @override
  Future<RemoteMessage?> initialMessage() async => launch?.future;

  String? nextToken = 'test-token';
  String? apple = 'test-apns';
  int prompts = 0, deleted = 0, tokenCalls = 0;
  Completer<String?>? pending;
  @override
  Future<NotificationSettings> requestPermission() async {
    prompts++;
    status = permissionResponse ?? status;
    return _Settings(status);
  }

  @override
  Future<NotificationSettings> settings() async => _Settings(status);
  @override
  Future<String?> token({String? webVapidKey}) async {
    tokenCalls++;
    if (pending != null) return pending!.future;
    return nextToken;
  }

  @override
  Future<String?> apnsToken() async => apple;
  @override
  Stream<String> get tokenRefresh => refresh.stream;
  @override
  Future<void> deleteToken() async {
    deleted++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Messaging sdk;
  late AuthBloc auth;
  late SharedPreferences prefs;
  late NotificationApi api;
  late PushBloc controller;
  late Dio dio;
  late List<RequestOptions> requests;
  late bool mismatch, removeFailure;
  late int user;
  const uuid = '9d3f0c1e-0000-4000-8000-000000000001';
  late int unread;
  late bool liked, readCommunity, readAssigned;
  late String message;
  late bool failRead;
  late bool firstRead;
  late bool multiple;
  int? registrationFailure;
  const session = SessionTokens(accessToken: 'fixture-only');
  Future<void> drain() =>
      Future<void>.delayed(const Duration(milliseconds: 25));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    sdk = _Messaging();
    user = 5;
    unread = 4;
    multiple = false;
    firstRead = false;
    liked = readAssigned = readCommunity = failRead = false;
    message = 'From API';
    registrationFailure = null;
    requests = [];
    mismatch = false;
    removeFailure = false;
    dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/'));
    dio.interceptors.add(AuthInterceptor(storage, auth, dio.options.baseUrl));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request);
          final action = request.uri.pathSegments.last;
          final body = request.data;

          void respond(Map<String, dynamic> data) => handler.resolve(
            Response<dynamic>(
              requestOptions: request,
              statusCode: 200,
              data: data,
            ),
          );
          if (action == 'unread-count') {
            return respond({'unread_count': unread});
          }
          if (action == 'mark-as-read') {
            if (failRead) return respond({'success': false});
            if (request.queryParameters['notification_id'] == uuid) {
              firstRead = true;
            }
            unread--;
            return respond({'message': 'Read', 'data': null});
          }
          if (request.path == 'assigned-notifications') {
            return respond({
              'data': [
                {
                  'id': uuid,
                  'title': 'Assigned notice',
                  'note': 'Review this.',
                  'read_at': readAssigned ? '2026-05-02' : null,
                },
              ],
            });
          }
          if (request.path == 'assigned-notifications/$uuid/read') {
            readAssigned = true;
            return respond({'status': 'ok'});
          }
          if (request.path == 'notifications/grouped') {
            return respond({
              'data': [
                {
                  'client_name': 'Client A',
                  'notifications': [
                    {
                      'id': uuid,
                      'data': {'message': 'Updated', 'application_id': 12},
                    },
                  ],
                },
              ],
              'has_more': false,
            });
          }
          if (request.path.startsWith('user-community/notifications')) {
            if (action == 'like') liked = !liked;
            if (action == 'read') readCommunity = true;
            final row = {
              'id': 7,
              'social_community_id': 3,
              'title_en': 'Community event',
              'title_ar': 'فعالية',
              'description_en': 'Open day',
              'read_by_me': readCommunity,
              'liked_by_me': liked,
              'likes_count': liked ? 1 : 0,
            };
            if (action != 'notifications') return respond({'data': row});
            return respond({
              'data': {
                'community': {'id': 3},
                'notifications': {
                  'current_page': 1,
                  'last_page': 1,
                  'data': [
                    row,
                    {...row, 'id': 8, 'social_community_id': 4},
                  ],
                },
              },
            });
          }
          if (request.path == 'notifications' &&
              request.queryParameters['page'] == 2) {
            return respond({
              'data': [
                {
                  'id': uuid,
                  'data': {'message': 'Repeated'},
                },
                {
                  'id': '9d3f0c1e-0000-4000-8000-000000000002',
                  'data': {'message': 'Older notice'},
                  'read_at': multiple ? null : '2026-05-01',
                },
              ],
              'page': 2,
              'has_more': false,
            });
          }
          if (action == 'register' && registrationFailure != null) {
            final status = registrationFailure!;
            handler.reject(
              status == 0
                  ? DioException.connectionError(
                      requestOptions: request,
                      reason: 'offline',
                    )
                  : DioException.badResponse(
                      statusCode: status,
                      requestOptions: request,
                      response: Response<void>(
                        requestOptions: request,
                        statusCode: status,
                      ),
                    ),
            );
            return;
          }
          if (action == 'remove' && removeFailure) {
            handler.reject(
              DioException.connectionError(
                requestOptions: request,
                reason: 'fixture',
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: request,
              statusCode: 200,
              data: {
                'success': true,
                if (request.path == 'notifications') 'has_more': true,
                'data': action == 'register'
                    ? {
                        'device_token': {
                          'device_id': mismatch
                              ? 'incorrect'
                              : body['device_id'],
                          'push_provider': 'firebase',
                          'platform': body['platform'],
                        },
                      }
                    : action == 'notifications'
                    ? [
                        {
                          'id': uuid,
                          'data': {
                            'message': message,
                            'link': 'https://example.invalid',
                          },
                          'conversation_title': 'Group',
                          'actor_name': 'Staff',
                          'read_at': firstRead ? '2026-05-01' : null,
                        },
                        if (request.path == 'notifications')
                          for (int i = 3; i <= 5; i++)
                            {
                              'id': '9d3f0c1e-0000-4000-8000-00000000000$i',
                              'data': {'message': 'Earlier notice $i'},
                              'read_at': multiple && i < 5
                                  ? null
                                  : '2026-05-01',
                            },
                      ]
                    : null,
              },
            ),
          );
        },
      ),
    );
    api = NotificationApi(dio, 'android');
    controller = PushBloc(
      auth: auth,
      api: api,
      messaging: sdk,
      prefs: prefs,
      currentUser: () async => user,
    )..start();
  });
  tearDown(() async {
    await controller.close();
    await sdk.refresh.close();
    await sdk.foreground.close();
    await sdk.opened.close();
    await auth.close();
    dio.close();
  });

  NotificationsListBloc inbox() => NotificationsListBloc(
    scope: NotificationsListScope(
      push: controller,
      revision: auth.revision,
      feed: InboxFeed.latest,
      destination: PushDestination.latest,
    ),
    communityRepository: _Membership(),
  );

  test(
    'general tap uses a single current-session receipt and refreshes the count',
    () async {
      await auth.signIn(session);
      final revision = auth.revision;
      controller.add(GeneralNotificationOpened(revision - 1, uuid));
      controller.add(GeneralNotificationOpened(revision, '42'));
      final updated = controller.stream.firstWhere(
        (state) => state.unreadCount == 3,
      );
      controller.add(GeneralNotificationOpened(revision, uuid));
      controller.add(GeneralNotificationOpened(revision, uuid));
      await updated;
      expect(firstRead, isTrue);
      expect(unread, 3);
      await auth.signOut();
      controller.add(GeneralNotificationOpened(revision, uuid));
      await drain();
      final receipt = requests
          .where((r) => r.path == 'notifications/mark-as-read')
          .single;
      expect(receipt.method, 'GET');
      expect(receipt.queryParameters, {'notification_id': uuid});
    },
  );

  test('an unconfirmed general read keeps the server count', () async {
    await auth.signIn(session);
    failRead = true;
    final updated = controller.stream.firstWhere(
      (state) => state.unreadCount == 4,
    );
    controller.add(GeneralNotificationOpened(auth.revision, uuid));
    await updated;
    expect(firstRead, isFalse);
    expect(unread, 4);
  });

  for (final slug in ['investors-club', 'private', 'unknown']) {
    test('community notification checks membership for $slug', () async {
      await auth.signIn(session);
      final bloc = NotificationsListBloc(
        scope: NotificationsListScope(
          push: controller,
          revision: auth.revision,
          feed: InboxFeed.community,
          destination: PushDestination.fromData({
            'scope': 'general',
            'link': '/community/$slug?tab=announcements',
            'notification_id': uuid,
          }),
        ),
        communityRepository: _Membership(),
      );
      addTearDown(bloc.close);
      await bloc.refreshFirstPage();
      if (slug == 'investors-club') {
        expect(bloc.state.community, 3);
        expect(bloc.state.items.single.title, 'Community event');
      } else {
        expect(bloc.state.open, PushDestination.latest);
        expect(requests, isEmpty);
      }
    });
  }

  test(
    'inbox paging deduplicates records and keeps confirmed reads across refresh',
    () async {
      await auth.signIn(session);
      final bloc = inbox();
      addTearDown(bloc.close);
      await bloc.refreshFirstPage();
      expect(bloc.state.items, hasLength(4));
      expect(bloc.state.more, isTrue);
      final loaded = bloc.stream.firstWhere(
        (state) => state.page == 2 && !state.loading,
      );
      bloc.add(const NotificationsMoreRequested());
      expect((await loaded).items, hasLength(5));
      expect(bloc.pagingController.value.keys, [1, 2]);
      expect(bloc.pagingController.value.hasNextPage, isFalse);
      final read = bloc.stream.firstWhere(
        (state) =>
            state.pendingNotificationIds.isEmpty && !state.items.first.unread,
      );
      bloc.add(NotificationReadRequested(bloc.state.items.first));
      await read;
      firstRead = false;
      await bloc.refreshFirstPage();
      expect(bloc.state.items.first.unread, isFalse);
      expect(bloc.pagingController.value.keys, [1]);
    },
  );

  test(
    'closing the inbox completes a pending refresh and ignores late pages',
    () async {
      await auth.signIn(session);
      final started = Completer<void>();
      final release = Completer<void>();
      dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.path == 'notifications') {
              started.complete();
              await release.future;
            }
            handler.next(options);
          },
        ),
      );
      final bloc = inbox();
      final pending = bloc.refreshFirstPage();
      await started.future;
      await bloc.close();
      await pending;
      release.complete();
      await drain();
      expect(bloc.state.items, isEmpty);
    },
  );

  test(
    'guest and denied permission never register or retrieve a token',
    () async {
      expect(await controller.setEnabled(user, true), PushResult.cancelled);
      expect(sdk.prompts, 0);
      await auth.signIn(session);
      sdk.status = AuthorizationStatus.denied;
      expect(await controller.setEnabled(user, true), PushResult.denied);
      expect(sdk.tokenCalls, 0);
      expect(requests, isEmpty);
      expect(controller.enabled, isFalse);
    },
  );
  test(
    'opt-in, refresh, removal and re-enrollment use one installation ID',
    () async {
      await auth.signIn(session);
      expect(await controller.setEnabled(user, true), PushResult.success);
      expect(controller.enabledFor(user), isTrue);
      final first = requests.single;
      expect(first.headers['Authorization'], 'Bearer fixture-only');
      expect(first.followRedirects, isFalse);
      expect(first.uri.path, '/api/chat/device-tokens/register');
      final id = first.data['device_id'];
      expect(first.data, {
        'fcm_token': 'test-token',
        'device_id': id,
        'platform': 'android',
        'push_provider': 'firebase',
      });
      sdk.refresh.add('refreshed');
      await drain();
      expect(requests.last.data['fcm_token'], 'refreshed');
      expect(requests.last.data['device_id'], id);
      expect(await controller.setEnabled(user, false), PushResult.success);
      expect(requests.last.path, 'chat/device-tokens/remove');
      expect(requests.last.data, {'device_id': id});
      sdk.refresh.add('ignored');
      await drain();
      expect(requests.length, 3);
      expect(sdk.deleted, 1);
      expect(await controller.setEnabled(user, true), PushResult.success);
      expect(requests.last.data['device_id'], id);
      expect(
        prefs.getKeys().map(prefs.get).join(),
        isNot(contains('test-token')),
      );
    },
  );
  test(
    'unexpected registration cannot enable push and diagnostic is sanitized',
    () async {
      await auth.signIn(session);
      mismatch = true;
      expect(await controller.setEnabled(user, true), PushResult.failed);
      await drain();
      expect(controller.enabled, isFalse);
      expect(requests.last.path, 'chat/device-tokens/diagnostic');
      expect(requests.last.data, {
        'stage': 'register_failed',
        'platform': 'android',
      });
    },
  );
  test(
    'Profile defaults on once and respects an opt-out across sessions',
    () async {
      await auth.signIn(session);
      expect(await controller.applyProfileDefault(user), PushResult.success);
      expect(controller.enabledFor(user), isTrue);
      expect(sdk.prompts, 0);
      expect(await controller.applyProfileDefault(user), PushResult.cancelled);
      expect(await controller.setEnabled(user, false), PushResult.success);
      await auth.signOut();
      await auth.signIn(session);
      expect(await controller.applyProfileDefault(user), PushResult.cancelled);
      expect(controller.enabledFor(user), isFalse);
      expect(sdk.tokenCalls, 1);
    },
  );
  test('Default cannot override denied notification permission', () async {
    await auth.signIn(session);
    sdk.status = AuthorizationStatus.denied;
    expect(await controller.applyProfileDefault(user), PushResult.denied);
    expect(controller.enabled, isFalse);
    await auth.signOut();
    await auth.signIn(session);
    expect(await controller.applyProfileDefault(user), PushResult.cancelled);
    expect(sdk.prompts, 1);
    expect(sdk.tokenCalls, 0);
    expect(requests, isEmpty);
  });
  test('missing token reports a stage without sharing credentials', () async {
    await auth.signIn(session);
    sdk.nextToken = null;
    expect(await controller.setEnabled(user, true), PushResult.unavailable);
    await drain();
    expect(requests.single.data, {'stage': 'no_token', 'platform': 'android'});
  });
  test('logout removes registration before credentials are cleared', () async {
    await auth.signIn(session);
    await controller.setEnabled(user, true);
    await controller.beforeLogout();
    expect(requests.last.path, 'chat/device-tokens/remove');
    expect(requests.last.headers['Authorization'], 'Bearer fixture-only');
    await auth.signOut();
    await auth.signIn(const SessionTokens(accessToken: 'other'));
    sdk.refresh.add('not-for-other-account');
    await drain();
    expect(requests.length, 2);
    expect(controller.enabled, isFalse);
    expect(sdk.deleted, 1);
  });
  test(
    'failed opt-out leaves the switch enabled and offline logout discards token',
    () async {
      await auth.signIn(session);
      await controller.setEnabled(user, true);
      removeFailure = true;
      expect(await controller.setEnabled(user, false), PushResult.failed);
      expect(controller.enabled, isTrue);
      await controller.beforeLogout();
      expect(controller.enabled, isFalse);
      expect(sdk.deleted, 1);
    },
  );
  test('a late token cannot bind to the next session', () async {
    await auth.signIn(session);
    sdk.pending = Completer();
    final enable = controller.setEnabled(user, true);
    await drain();
    sdk.refresh.add('also-too-late');
    await drain();
    await auth.signOut();
    await auth.signIn(const SessionTokens(accessToken: 'new-session'));
    sdk.pending!.complete('too-late');
    expect(await enable, PushResult.cancelled);
    expect(requests, isEmpty);
  });
  test(
    'restart checks owner, restores permission without prompting, detects revocation',
    () async {
      await auth.signIn(session);
      await controller.setEnabled(user, true);
      await controller.close();
      controller = PushBloc(
        auth: auth,
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => user,
      )..start();
      await drain();
      expect(controller.enabledFor(user), isTrue);
      expect(sdk.prompts, 1);
      sdk.status = AuthorizationStatus.denied;
      await controller.restore();
      expect(controller.enabled, isFalse);
      expect(requests.last.path, 'chat/device-tokens/remove');
    },
  );
  test('another signed-in user does not inherit a stored opt-in', () async {
    await auth.signIn(session);
    await controller.setEnabled(user, true);
    await controller.close();
    user = 88;
    controller = PushBloc(
      auth: auth,
      api: api,
      messaging: sdk,
      prefs: prefs,
      currentUser: () async => user,
    )..start();
    await drain();
    expect(controller.enabled, isFalse);
    expect(requests.length, 1);
    expect(sdk.deleted, 1);
  });
  test(
    'inbox only reads the signed-in account and never follows payload links',
    () async {
      await auth.signIn(session);
      final rev = auth.revision;
      expect((await api.latest(rev, chat: false)).first.text, 'From API');
      expect((await api.latest(rev, chat: true)).single.text, 'Group · Staff');
      expect(requests.map((r) => r.uri.path), [
        '/api/notifications',
        '/api/chat/notifications',
      ]);
      expect(requests.every((r) => r.method == 'GET'), isTrue);
      await auth.signOut();
      await expectLater(
        api.latest(rev, chat: false),
        throwsA(isA<DioException>()),
      );
      expect(requests.length, 2);
    },
  );

  test('logout after opt-out does not submit another removal', () async {
    await auth.signIn(session);
    await controller.setEnabled(user, true);
    await controller.setEnabled(user, false);
    await controller.beforeLogout();
    expect(requests.length, 2);
    expect(sdk.deleted, 1);
  });

  test('revocation while offline clears consent and drops the token', () async {
    await auth.signIn(session);
    await controller.setEnabled(user, true);
    removeFailure = true;
    sdk.status = AuthorizationStatus.denied;
    expect(await controller.restore(), PushResult.failed);
    expect(sdk.deleted, 1);
    sdk.status = AuthorizationStatus.authorized;
    await controller.restore();
    expect(controller.enabled, isFalse);
    expect(requests.length, 2);
  });

  test(
    'fresh token during registration must supersede previous token',
    () async {
      await auth.signIn(session);
      final start = Completer<void>(), release = Completer<void>();
      dio.interceptors.insert(
        1,
        InterceptorsWrapper(
          onRequest: (request, handler) async {
            if (request.path.endsWith('/register') && !start.isCompleted) {
              start.complete();
              await release.future;
            }
            handler.next(request);
          },
        ),
      );
      final first = controller.setEnabled(user, true);
      await start.future;
      sdk.refresh.add('intermediate');
      sdk.refresh.add('token-after-rotation');
      await drain();
      release.complete();
      expect(await first, PushResult.success);
      expect(requests, hasLength(2));
      expect(requests.last.data['fcm_token'], 'token-after-rotation');
    },
  );
  test(
    'biometric cold launch followed by valid unlock retains opt-in',
    () async {
      await auth.signIn(session);
      await controller.setEnabled(user, true);
      await controller.close();
      await auth.close();
      final disk = TokenStorage(const FlutterSecureStorage());
      await disk.save(session);
      final saved = (await disk.readForBiometrics())!;
      expect(
        await disk.configureBiometrics(
          expected: saved,
          revision: disk.biometricRevision,
          userId: user,
        ),
        isTrue,
      );
      final restarted = TokenStorage(const FlutterSecureStorage());
      auth = AuthBloc(storage: restarted);
      dio.interceptors.removeWhere((i) => i is AuthInterceptor);
      dio.interceptors.insert(
        0,
        AuthInterceptor(restarted, auth, dio.options.baseUrl),
      );
      controller = PushBloc(
        auth: auth,
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => user,
      )..start();
      await auth.restore();
      await drain();
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await restarted.read(), isNull);
      expect(controller.enabled, isFalse);
      expect(PushBloc.hasOptIn(prefs), isTrue);
      expect(sdk.deleted, 0);
      expect(requests, hasLength(1));
      final protected = (await restarted.readForBiometrics())!;
      expect(
        await restarted.unlockBiometrics(
          protected,
          restarted.biometricRevision,
        ),
        isTrue,
      );
      await auth.restore();
      await drain();
      expect(auth.state, AuthStatus.authenticated);

      expect(controller.enabledFor(user), isTrue);
      expect(sdk.prompts, 1);
      expect(requests, hasLength(2));
      await auth.lockSavedSession();
      await drain();
      expect(controller.enabled, isFalse);
      expect(sdk.deleted, 0);
      await auth.signOut();
      await drain();
      expect(PushBloc.hasOptIn(prefs), isFalse);
      expect(sdk.deleted, 1);
    },
  );

  test(
    'offline restart preserves consent and retries once on resume',
    () async {
      await auth.signIn(session);
      await controller.setEnabled(user, true);
      await controller.close();
      registrationFailure = 0;
      controller = PushBloc(
        auth: auth,
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => user,
      )..start();
      await drain();
      expect(sdk.deleted, 0);
      expect(controller.enabledFor(user), isTrue);
      expect(requests, hasLength(2));
      registrationFailure = null;
      sdk.nextToken = 'current';
      expect(await controller.restore(), PushResult.success);
      expect(requests.last.data['fcm_token'], 'current');
      await controller.restore();
      expect(requests, hasLength(3));
      expect(sdk.prompts, 1);
    },
  );

  test(
    'server error during refresh preserves the working registration',
    () async {
      await auth.signIn(session);
      await controller.setEnabled(user, true);
      registrationFailure = 503;
      sdk.refresh.add('rotated');
      await drain();
      expect(sdk.deleted, 0);
      expect(controller.enabledFor(user), isTrue);
      expect(PushBloc.hasOptIn(prefs), isTrue);
      registrationFailure = null;
      sdk.nextToken = 'latest';
      await controller.restore();
      expect(requests.last.data['fcm_token'], 'latest');
      expect(requests, hasLength(3));
    },
  );

  test('a failed first registration never opts the user in', () async {
    await auth.signIn(session);
    registrationFailure = 503;
    expect(await controller.setEnabled(user, true), PushResult.failed);
    registrationFailure = null;
    sdk.refresh.add('ignored');
    await drain();
    expect(await controller.restore(), PushResult.cancelled);
    expect(controller.enabled, isFalse);
    expect(PushBloc.hasOptIn(prefs), isFalse);
    expect(requests.where((r) => r.path.endsWith('/register')), hasLength(1));
  });

  test('expired credentials invalidate the saved opt-in', () async {
    await auth.signIn(session);
    await controller.setEnabled(user, true);
    final storage = TokenStorage(const FlutterSecureStorage());
    await storage.save(session.copyWith(accessExpiresAt: DateTime.utc(2000)));
    await auth.restore();
    await drain();
    expect(auth.state, AuthStatus.unauthenticated);
    expect(PushBloc.hasOptIn(prefs), isFalse);
    expect(sdk.deleted, 1);
  });

  test(
    'grouped notifications are restricted to the four portal roles',
    () async {
      for (final role in ['Owner', 'Admin', 'Manager', 'Accounts']) {
        expect(NotificationInbox.canGroup({role}), isTrue);
      }
      expect(
        NotificationInbox.canGroup({
          'Client',
          'Marketing',
          'CorporateAdmin',
          'PartnerOwner',
        }),
        isFalse,
      );
      await auth.signIn(session);
      final page = await api.page(auth.revision, InboxFeed.grouped);
      final item = page.items.single;
      expect(item.group, 'Client A');
      expect(item.destination.payload, 'application:12');
      expect(item.unread, isTrue);
      final updated = await api.markRead(
        auth.revision,
        InboxFeed.grouped,
        item,
      );
      expect(updated.unread, isFalse);
      expect(requests.last.method, 'GET');
      expect(requests.last.path, 'notifications/mark-as-read');
      expect(requests.last.queryParameters, {'notification_id': uuid});
      expect(requests.last.headers['Cache-Control'], 'no-store');
      await api.markRead(auth.revision, InboxFeed.grouped, updated);
      expect(requests, hasLength(2));
    },
  );

  test(
    'community pages stay in the chosen group and use localized API text',
    () async {
      await auth.signIn(session);
      final page = await api.page(
        auth.revision,
        InboxFeed.community,
        communityId: 3,
        arabic: true,
      );
      final item = page.items.single;
      expect(item.title, 'فعالية');
      expect(item.text, 'Open day');
      expect(requests.single.queryParameters['social_community_id'], 3);
      final likedItem = await api.toggleLike(auth.revision, item, arabic: true);
      expect(likedItem.liked, isTrue);
      expect(likedItem.unread, isTrue);
      final unliked = await api.toggleLike(auth.revision, likedItem);
      expect(unliked.likes, 0);
      final read = await api.markRead(
        auth.revision,
        InboxFeed.community,
        unliked,
      );
      expect(read.unread, isFalse);
      expect(requests.skip(1).every((r) => r.method == 'POST'), isTrue);
      expect(requests.last.path, 'user-community/notifications/7/read');
      await expectLater(
        api.page(auth.revision, InboxFeed.community, communityId: 4),
        throwsFormatException,
      );
    },
  );

  test('read actions never cross accounts or accept unsafe paths', () async {
    await auth.signIn(session);
    final revision = auth.revision;
    final assigned = (await api.page(
      revision,
      InboxFeed.assigned,
    )).items.single;
    await expectLater(
      api.markRead(
        revision,
        InboxFeed.assigned,
        const InboxItem('unsafe', null, true, id: '../admin'),
      ),
      throwsFormatException,
    );
    await auth.signOut();
    await auth.signIn(const SessionTokens(accessToken: 'new-session'));
    await expectLater(
      api.markRead(revision, InboxFeed.assigned, assigned),
      throwsA(isA<DioException>()),
    );
    expect(requests, hasLength(1));
    expect(readAssigned, isFalse);
  });

  test(
    'unread counts work without device opt-in and ignore late responses',
    () async {
      await controller.refreshInbox();
      expect(requests, isEmpty);
      await auth.signIn(session);
      final start = Completer<void>(), release = Completer<void>();
      dio.interceptors.insert(
        1,
        InterceptorsWrapper(
          onRequest: (r, h) async {
            if (!start.isCompleted) {
              start.complete();
              await release.future;
              h.resolve(
                Response<dynamic>(
                  requestOptions: r,
                  statusCode: 200,
                  data: {'unread_count': 99},
                ),
              );
            } else {
              h.next(r);
            }
          },
        ),
      );
      final pending = controller.refreshInbox();
      await start.future;
      await controller.refreshInbox();
      expect(controller.unreadCount, 4);
      release.complete();
      await pending;
      expect(controller.unreadCount, 4);
      await auth.signOut();
      expect(controller.unreadCount, isNull);
      expect(sdk.prompts, 0);
    },
  );

  test(
    'local tap payloads allow typed IDs only and discard URLs and text',
    () async {
      for (final data in <Map<String, dynamic>>[
        {'notification_id': uuid},
        {'application_id': '42'},
        {'appointment_id': '5'},
        {'assigned_notification_id': uuid},
        {'community_notification_id': '7', 'social_community_id': 3},
      ]) {
        final alert = PushAlert.fromMessage(
          RemoteMessage(
            data: {
              ...data,
              'title': 'Private text',
              'url': 'https://example.invalid',
              'unread_count': '4',
            },
          ),
        )!;
        final plugin = _Plugin();
        await PushAlerts(plugin: plugin).show(alert);
        expect(plugin.details?.android?.number, 4);
        expect(plugin.tap, isNot(contains('Private')));
        expect(plugin.tap, isNot(contains('http')));
        expect(
          PushDestination.decode(plugin.tap)?.payload,
          alert.destination.payload,
        );
        expect(alert.destination, isNot(PushDestination.latest));
      }
      for (final value in [
        'application:0',
        'appointment:../../2',
        'assigned:/x',
        'community:2:3:4',
        'https://example.invalid',
      ]) {
        expect(PushDestination.decode(value), isNull);
      }
      expect(
        PushDestination.fromData({
          'link': '/portal/foo',
          'application_id': '0',
        }),
        PushDestination.latest,
      );
    },
  );

  testWidgets(
    'Mark all read retries only unread records, including later pages',
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: '111 Group',
        packageName: 'test',
        version: '1',
        buildNumber: '1',
        buildSignature: '',
      );
      addTearDown(resetInjection);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      multiple = true;
      await pumpAuthApp(
        tester,
        theme: ThemeMode.dark,
        route: const HomeRoute(children: [AccountRoute()]),
        afterInjection: () async {
          await AccountDesignFixture.install();
          await getIt<AuthBloc>().signIn(session);
          dio.interceptors.removeWhere((i) => i is AuthInterceptor);
          dio.interceptors.insert(
            0,
            AuthInterceptor(
              getIt<TokenStorage>(),
              getIt<AuthBloc>(),
              dio.options.baseUrl,
            ),
          );
        },
      );
      unawaited(controller.close());
      controller = PushBloc(
        auth: getIt<AuthBloc>(),
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => 101,
      );
      final context =
          getIt<AppRouter>().navigatorKey.currentState!.overlay!.context;
      var reads = 0;
      dio.interceptors.insert(
        1,
        InterceptorsWrapper(
          onRequest: (r, h) {
            if (r.path == 'notifications/mark-as-read' && ++reads == 2) {
              h.resolve(
                Response<dynamic>(
                  requestOptions: r,
                  statusCode: 200,
                  data: {'success': false},
                ),
              );
            } else {
              h.next(r);
            }
          },
        ),
      );
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          roles: {'Client'},
          userId: 101,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enable push notifications'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notification-toggle')));
      await tester.pumpAndSettle();
      expect(controller.enabledFor(101), isTrue);
      await tester.tap(find.byKey(const ValueKey('notification-toggle')));
      await tester.pumpAndSettle();
      expect(controller.enabled, isFalse);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(unread, 3);
      expect(
        find.textContaining('Some notifications could not'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(reads, 5);
      expect(unread, 0);
      expect(controller.unreadCount, 0);
      expect(
        requests
            .where((r) => r.path == 'notifications/mark-as-read')
            .map((r) => r.queryParameters['notification_id'])
            .toSet(),
        hasLength(4),
      );
      await tester.tap(find.text('Unread · 0'));
      await tester.pumpAndSettle();
      expect(find.text('You’re all caught up.'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Arabic grouped inbox on a compact phone stays scoped to the session',
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: '111 Group',
        packageName: 'test',
        version: '1',
        buildNumber: '1',
        buildSignature: '',
      );
      addTearDown(resetInjection);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpAuthApp(
        tester,
        language: LanguageEnum.arabic,
        route: const HomeRoute(children: [AccountRoute()]),
        afterInjection: () async {
          await AccountDesignFixture.install();
          await getIt<AuthBloc>().signIn(session);
          dio.interceptors.removeWhere((i) => i is AuthInterceptor);
          dio.interceptors.insert(
            0,
            AuthInterceptor(
              getIt<TokenStorage>(),
              getIt<AuthBloc>(),
              dio.options.baseUrl,
            ),
          );
        },
      );
      unawaited(controller.close());
      controller = PushBloc(
        auth: getIt<AuthBloc>(),
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => 101,
      );
      final context =
          getIt<AppRouter>().navigatorKey.currentState!.overlay!.context;
      unawaited(
        NotificationInbox.show(context, controller, roles: {'Accounts'}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notification-feeds')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حسب العميل'));
      await tester.pumpAndSettle();
      expect(find.text('Client A'), findsOneWidget);
      expect(find.text('Updated'), findsOneWidget);
      expect(requests.last.path, 'notifications/grouped');
      await tester.tap(find.byTooltip('تحديد كمقروء'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('تحديد كمقروء'), findsNothing);
      expect(find.text('Client A'), findsOneWidget);
      await getIt<AuthBloc>().signOut();
      await tester.pumpAndSettle();
      expect(find.text('Client A'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'record taps use the authorized calendar and application detail route',
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: '111 Group',
        packageName: 'test',
        version: '1',
        buildNumber: '1',
        buildSignature: '',
      );
      addTearDown(resetInjection);
      final calendar = _Calendar();
      await pumpAuthApp(
        tester,
        route: const HomeRoute(children: [AccountRoute()]),
        afterInjection: () async {
          await AccountDesignFixture.install();
          await getIt<AuthBloc>().signIn(session);
          dio.interceptors.removeWhere((i) => i is AuthInterceptor);
          dio.interceptors.insert(
            0,
            AuthInterceptor(
              getIt<TokenStorage>(),
              getIt<AuthBloc>(),
              dio.options.baseUrl,
            ),
          );
          await getIt.unregister<AppointmentsRepository>();
          getIt.registerSingleton<AppointmentsRepository>(calendar);
          await getIt.unregister<ApplicationsRepository>();
          getIt.registerSingleton<ApplicationsRepository>(_Applications());
        },
      );
      unawaited(controller.close());
      controller = PushBloc(
        auth: getIt<AuthBloc>(),
        api: api,
        messaging: sdk,
        prefs: prefs,
        currentUser: () async => 101,
      );
      final context =
          getIt<AppRouter>().navigatorKey.currentState!.overlay!.context;
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          destination: PushDestination.fromData({'appointment_id': '999'}),
        ),
      );
      await tester.pumpAndSettle();
      expect(calendar.details, 0);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          destination: PushDestination.fromData({'appointment_id': 45}),
        ),
      );
      await tester.pumpAndSettle();
      expect(calendar.details, 1);
      expect(find.text('Appointment from calendar'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          destination: PushDestination.fromData({'application_id': '12'}),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ApplicationDetailScreen>(
              find.byType(ApplicationDetailScreen),
            )
            .applicationId,
        '12',
      );
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          destination: PushDestination.fromData({
            'scope': 'general',
            'link': '/portal/appointment-management',
            'notification_id': uuid,
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const PageStorageKey('appointments-list-scroll')),
        findsOneWidget,
      );
      expect(firstRead, isTrue);
      expect(unread, 3);
      unawaited(
        NotificationInbox.show(
          context,
          controller,
          destination: PushDestination.fromData({
            'scope': 'general',
            'link': '/portal/application-management/application/42/show-tasks',
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ApplicationDetailScreen>(
              find.byType(ApplicationDetailScreen),
            )
            .applicationId,
        '42',
      );
      expect(find.byKey(const ValueKey('application-tasks')), findsOneWidget);
      expect(find.text('Confirm address'), findsOneWidget);
      expect(find.text('Attach photo'), findsOneWidget);
      expect(find.byKey(const ValueKey('application-upload-1')), findsNothing);
      expect(
        find.byKey(const ValueKey('application-upload-2')),
        findsOneWidget,
      );
      expect(unread, 3);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final guest in [false, true]) {
    testWidgets('Home bell opens the protected inbox (guest=$guest)', (
      tester,
    ) async {
      addTearDown(resetInjection);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final alerts = _Alerts();
      unread = 1;
      await pumpAuthApp(
        tester,
        route: const HomeRoute(children: [HomeOverviewRoute()]),
        language: guest ? LanguageEnum.arabic : LanguageEnum.english,
        afterInjection: () async {
          await AccountDesignFixture.install();
          if (!guest) await getIt<AuthBloc>().signIn(session);
          await getIt.unregister<FirebaseMessagingService>();
          getIt.registerSingleton<FirebaseMessagingService>(sdk);
          dio.interceptors.removeWhere((i) => i is AuthInterceptor);
          dio.interceptors.insert(
            0,
            AuthInterceptor(
              getIt<TokenStorage>(),
              getIt<AuthBloc>(),
              dio.options.baseUrl,
            ),
          );
          await getIt.unregister<Dio>();
          getIt.registerSingleton<Dio>(dio);
        },
        wrapApp: (app) =>
            PushHost(platform: 'android', alerts: alerts, child: app),
      );
      final bell = find.byKey(const ValueKey('home-notifications'));
      final dot = find.byKey(const ValueKey('home-notifications-unread'));
      expect(tester.getSize(bell).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(bell).height, greaterThanOrEqualTo(48));
      final language = find.byKey(const ValueKey('home-language'));
      expect(
        tester.getCenter(bell).dx,
        guest
            ? lessThan(tester.getCenter(language).dx)
            : greaterThan(tester.getCenter(language).dx),
      );
      expect(dot, guest ? findsNothing : findsOneWidget);
      await tester.tap(bell);
      await tester.pumpAndSettle();
      if (guest) {
        expect(getIt<AppRouter>().current.name, SignInRoute.name);
        expect(requests, isEmpty);
        expect(find.byType(NotificationInbox), findsNothing);
      } else {
        expect(find.byType(NotificationInbox), findsOneWidget);
        expect(find.text('From API'), findsOneWidget);
        await tester.tap(find.byTooltip('Mark as read'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('notification-back')));
        await tester.pumpAndSettle();
        expect(bell, findsOneWidget);
        expect(dot, findsNothing);
      }
      expect(sdk.prompts, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  Future<_Alerts> pumpPushHost(
    WidgetTester tester, {
    bool optedIn = false,
  }) async {
    PackageInfo.setMockInitialValues(
      appName: '111 Group',
      packageName: 'test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    addTearDown(resetInjection);
    final alerts = _Alerts();
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [AccountRoute()]),
      afterInjection: () async {
        await AccountDesignFixture.install();
        if (optedIn) {
          await getIt<SharedPreferences>().setInt('one11.dev.push.owner', 101);
        }
        await getIt.unregister<CommunityBrowseRepository>();
        getIt.registerSingleton<CommunityBrowseRepository>(_Membership());
        await getIt<AuthBloc>().signIn(session);
        await getIt.unregister<FirebaseMessagingService>();
        getIt.registerSingleton<FirebaseMessagingService>(sdk);
        dio.interceptors.removeWhere((i) => i is AuthInterceptor);
        dio.interceptors.insert(
          0,
          AuthInterceptor(
            getIt<TokenStorage>(),
            getIt<AuthBloc>(),
            dio.options.baseUrl,
          ),
        );
        await getIt.unregister<Dio>();
        getIt.registerSingleton<Dio>(dio);
      },
      wrapApp: (app) =>
          PushHost(platform: 'android', alerts: alerts, child: app),
    );
    return alerts;
  }

  testWidgets(
    'launch, background and foreground taps read only the opened general notification',
    (tester) async {
      sdk.launch = Completer<RemoteMessage?>();
      final alerts = await pumpPushHost(tester, optedIn: true);
      expect(getIt<PushBloc>().enabledFor(101), isTrue);
      RemoteMessage notice(String link, String id) => RemoteMessage(
        notification: const RemoteNotification(
          title: 'Test notice',
          body: 'Example',
        ),
        data: {'scope': 'general', 'link': link, 'notification_id': id},
      );
      Iterable<Object?> receipts() => requests
          .where((r) => r.path == 'notifications/mark-as-read')
          .map((r) => r.queryParameters['notification_id']);
      const second = '9d3f0c1e-0000-4000-8000-000000000002';
      const third = '9d3f0c1e-0000-4000-8000-000000000003';
      expect(receipts(), isEmpty);
      sdk.launch!.complete(notice('/portal/assigned-notifications', uuid));
      await tester.pumpAndSettle();
      expect(find.text('Assigned notice'), findsOneWidget);
      expect(receipts(), [uuid]);
      expect(readAssigned, isFalse);
      sdk.opened.add(
        notice('/community/investors-club?tab=announcements', second),
      );
      await tester.pumpAndSettle();
      expect(find.text('Community event'), findsOneWidget);
      expect(readCommunity, isFalse);
      expect(receipts(), [uuid, second]);
      sdk.foreground.add(notice('/portal/client-letters', third));
      await tester.pumpAndSettle();
      expect(receipts(), [uuid, second]);
      expect(alerts.shown.single.count, 2);
      alerts.open(
        PushDestination.decode(alerts.shown.single.destination.payload)!,
      );
      await tester.pumpAndSettle();
      expect(find.text('From API'), findsOneWidget);
      expect(receipts(), [uuid, second, third]);
      expect(find.byType(NotificationInbox), findsOneWidget);
      expect(getIt<PushBloc>().unreadCount, 1);
      await tester.tap(find.byKey(const ValueKey('notification-back')));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('First profile visit asks once and the switch stays editable', (
    tester,
  ) async {
    sdk.status = AuthorizationStatus.notDetermined;
    sdk.permissionResponse = AuthorizationStatus.authorized;
    await pumpPushHost(tester);
    final row = find.byKey(
      const ValueKey('account-row-notificationPreference'),
    );
    await Scrollable.ensureVisible(tester.element(row), alignment: 0.35);
    await tester.pumpAndSettle();
    bool enabled() => tester
        .widget<AccountToggle>(
          find.descendant(of: row, matching: find.byType(AccountToggle)),
        )
        .value;
    expect(sdk.prompts, 1);
    expect(enabled(), isTrue);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(enabled(), isFalse);
    expect(sdk.prompts, 1);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(enabled(), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Account switch, bell and push taps use authenticated inbox data',
    (tester) async {
      final alerts = await pumpPushHost(tester);
      expect(sdk.prompts, 0);
      final toggle = find.byKey(
        const ValueKey('account-row-notificationPreference'),
      );
      await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.35);
      await tester.pumpAndSettle();
      expect(getIt<PushBloc>().enabledFor(101), isTrue);
      expect(requests.map((r) => r.path), [
        'notifications/unread-count',
        'chat/device-tokens/register',
      ]);
      expect(
        find.byKey(const ValueKey('account-unread-count')),
        findsOneWidget,
      );
      final bell = find.byKey(const ValueKey('account-notifications'));
      await Scrollable.ensureVisible(tester.element(bell), alignment: 0.3);
      await tester.pumpAndSettle();
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.text('From API'), findsOneWidget);
      expect(find.text('Grouped'), findsNothing);
      expect(find.text('Unread · 4'), findsOneWidget);
      expect(find.text('Disable push notifications'), findsOneWidget);
      await tester.tap(find.text('Unread · 4'));
      await tester.pumpAndSettle();
      expect(find.text('Earlier notice 3'), findsNothing);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.path.endsWith('mark-as-read')), isEmpty);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Older notice'), findsOneWidget);
      expect(find.text('Repeated'), findsNothing);
      expect(find.text('Page 2'), findsOneWidget);
      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Older notice'), findsNothing);
      expect(find.text('Page 1'), findsOneWidget);
      failRead = true;
      await tester.tap(find.byTooltip('Mark as read'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Mark as read'), findsOneWidget);
      expect(unread, 4);
      failRead = false;
      await tester.tap(find.byTooltip('Mark as read'));
      await tester.pumpAndSettle();
      expect(unread, 3);
      expect(getIt<PushBloc>().unreadCount, 3);
      expect(find.byTooltip('Mark as read'), findsNothing);
      message = 'Fresh notice';
      sdk.foreground.add(const RemoteMessage(data: {'type': 'update'}));
      await tester.pumpAndSettle();
      expect(find.text('Fresh notice'), findsOneWidget);
      expect(alerts.shown, isEmpty);
      message = 'From API';
      await tester.drag(find.text('Fresh notice'), const Offset(0, 380));
      await tester.pumpAndSettle();
      expect(find.text('From API'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notification-feeds')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assigned'));
      await tester.pumpAndSettle();
      expect(find.text('Assigned notice'), findsOneWidget);
      await tester.tap(find.text('Assigned notice'));
      await tester.pumpAndSettle();
      expect(readAssigned, isTrue);
      sdk.opened.add(
        const RemoteMessage(
          data: {'community_notification_id': '7', 'social_community_id': '3'},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Community event'), findsOneWidget);
      expect(find.text('Private group'), findsNothing);
      expect(readCommunity, isFalse);
      await tester.tap(find.text('Like (0)'));
      await tester.pumpAndSettle();
      expect(find.text('Unlike (1)'), findsOneWidget);
      expect(readCommunity, isFalse);
      await tester.tap(find.text('Community event'));
      await tester.pumpAndSettle();
      expect(readCommunity, isTrue);
      alerts.open(PushDestination.latest);
      await tester.pumpAndSettle();
      sdk.opened.add(const RemoteMessage(data: {'conversation_id': '100'}));
      await tester.pumpAndSettle();
      expect(find.text('Group · Staff'), findsOneWidget);
      expect(find.byKey(const ValueKey('notification-back')), findsOneWidget);
      final beforeRefresh = requests.length;
      alerts.open(PushDestination.chat);
      await tester.pumpAndSettle();
      expect(requests, hasLength(beforeRefresh + 1));
      expect(requests.last.path, 'chat/notifications');
      alerts.open(PushDestination.latest);
      await tester.pumpAndSettle();
      expect(find.text('From API'), findsOneWidget);
      expect(find.text('Group · Staff'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('notification-feeds')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chat'));
      await tester.pumpAndSettle();
      expect(find.text('Group · Staff'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notification-back')));
      await tester.pumpAndSettle();
      sdk.foreground.add(
        const RemoteMessage(
          notification: RemoteNotification(
            title: 'Account update',
            body: 'Details',
          ),
          data: {'link': 'https://example.invalid'},
        ),
      );
      await tester.pumpAndSettle();
      expect(alerts.shown.single.title, 'Account update');
      expect(alerts.shown.single.count, 3);
      expect(find.text('Open'), findsNothing);
      alerts.open(alerts.shown.single.destination);
      await tester.pumpAndSettle();
      expect(find.text('From API'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notification-back')));
      await tester.pumpAndSettle();
      sdk.opened.add(const RemoteMessage(data: {'conversation_id': '8'}));
      await tester.pumpAndSettle();
      expect(find.text('Group · Staff'), findsOneWidget);
      await getIt<AuthBloc>().signOut();
      await tester.pumpAndSettle();
      expect(find.text('Group · Staff'), findsNothing);
      sdk.foreground.add(const RemoteMessage(data: {'title': 'private'}));
      alerts.open(PushDestination.chat);
      await tester.pumpAndSettle();
      expect(alerts.shown.length, 1);
      expect(find.text('Group · Staff'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('standard background and terminated alerts stay with the OS', () {
    const message = RemoteMessage(
      notification: RemoteNotification(title: 'OS alert', body: 'body'),
      data: {'title': 'data', 'body': 'data'},
    );
    expect(PushAlert.fromMessage(message, background: true), isNull);
    expect(PushAlert.fromMessage(message)?.title, 'OS alert');
    expect(PushAlert.fromMessage(message)?.body, 'body');
  });

  test('silent, empty and malformed data do not create an alert', () {
    for (final data in <Map<String, dynamic>>[
      {},
      {'title': '  ', 'body': false},
      {'conversation_id': 7},
    ]) {
      final message = RemoteMessage(data: data);
      expect(PushAlert.fromMessage(message), isNull);
      expect(PushAlert.fromMessage(message, background: true), isNull);
    }
  });

  test('data-only alerts use the logo and allowlisted inbox tap', () async {
    const message = RemoteMessage(
      data: {
        'notification_id': '132',
        'title': '  Group  ',
        'body': 'Chat',
        'conversation_id': '3',
        'url': 'https://example.invalid',
      },
    );
    final alert = PushAlert.fromMessage(message, background: true)!;
    expect(alert.id, 132);
    expect(alert.title, 'Group');
    expect(alert.destination, PushDestination.chat);
    final plugin = _Plugin();
    await PushAlerts(plugin: plugin).show(alert);
    expect(plugin.tap, 'chat');
    expect(plugin.details?.android?.icon, 'ic_one11_notification');
    expect(
      plugin.details?.android?.largeIcon,
      isA<DrawableResourceAndroidBitmap>(),
    );
    expect(plugin.details?.android?.channelId, 'one11_alerts');
    expect(plugin.details?.android?.importance, Importance.high);
    expect(plugin.details?.iOS?.presentBanner, isTrue);
  });
}
