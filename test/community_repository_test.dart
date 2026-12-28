import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/data/datasources/profile_remote_datasource.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/community/data/datasources/community_remote_datasource.dart';
import 'package:one11_group/features/community/data/repositories/community_repository_impl.dart';
import 'package:one11_group/features/community/domain/entities/community_setup.dart';
import 'package:one11_group/features/community/presentation/blocs/community/community_bloc.dart';

class Config implements Configuration {
  @override
  String get baseUrl => 'https://api.test/api/';
}

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  String? failingPath;
  int status = 200;
  Object? failureBody;
  String nationality = 'United Arab Emirates';
  String mobile = '0501234567';
  int joinedUser = 101, joinedCommunity = 3;
  Completer<void>? pendingJoin;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(o);
    Object? data;
    if (o.path == 'profile') {
      data = {
        'id': 101,
        'name': 'Member',
        'lastName': 'Client',
        'mobile': mobile,
        'areaCode': '971',
        'nationality': nationality,
        'social_community_id': 3,
        'job_title': 'Engineer',
        'visa_nationality': 'AE',
      };
    } else if (o.path.endsWith('nationalities')) {
      data = [
        {
          'label': 'United Arab Emirates',
          'value': 'United Arab Emirates',
          'nationality': 'Emirati',
        },
        {'label': 'Canada', 'value': 'Canada', 'nationality': 'Canadian'},
      ];
    } else if (o.path.endsWith('communities')) {
      data = o.queryParameters['nationality'] == 'Canada'
          ? [
              {
                'id': null,
                'value': '__default__',
                'en_name': 'Canada',
                'is_default': true,
              },
            ]
          : [
              {
                'id': 3,
                'value': 3,
                'en_name': 'UAE Community',
                'ar_name': 'مجتمع الإمارات',
              },
            ];
    } else if (o.path.endsWith('join')) {
      if (pendingJoin != null) await pendingJoin!.future;
      data = {'id': joinedUser, 'social_community_id': joinedCommunity};
    } else {
      throw StateError('Unexpected request');
    }
    return ResponseBody.fromString(
      jsonEncode(
        o.path == failingPath
            ? failureBody
            : {
                'message': o.path.endsWith('join')
                    ? 'Community has been joined.'
                    : '',
                'data': data,
              },
      ),
      o.path == failingPath ? status : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Adapter adapter;
  late AuthBloc auth;
  late TokenStorage storage;
  late Dio dio;
  late CommunityRepositoryImpl repository;
  late CommunityBloc bloc;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(const SessionTokens(accessToken: 'community-test-token'));
    adapter = Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, Config().baseUrl));
    repository = CommunityRepositoryImpl(
      CommunityRemoteDataSource(dio, Config()),
      ProfileRemoteDataSource(dio, Config()),
      Config(),
      auth,
    );
    bloc = CommunityBloc(communityRepository: repository);
  });
  tearDown(() async {
    await bloc.close();
    await auth.close();
    dio.close();
  });
  test(
    'setup combines private profile, country-name options and matching communities',
    () async {
      final setup = (await repository.getSetup()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(setup.name, 'Member Client');
      expect(setup.mobile, '+971 0501234567');
      expect(setup.nationalityId, 'United Arab Emirates');
      expect(setup.communityId, '3');
      expect(setup.occupation, 'Engineer');
      expect(setup.nationalities.first.id, 'United Arab Emirates');
      expect(adapter.requests.last.queryParameters, {
        'nationality': 'United Arab Emirates',
      });
      expect(
        adapter.requests.every(
          (o) => o.headers['Authorization'] == 'Bearer community-test-token',
        ),
        isTrue,
      );
    },
  );
  test(
    'changing nationality clears old community and preserves edited occupation',
    () async {
      bloc.add(CommunityRequested());
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      bloc.add(CommunityNationalitySelected('Canada', occupation: 'Designer'));
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      final setup = bloc.state.data!.setup;
      expect(setup.nationalityId, 'Canada');
      expect(setup.communityId, '__default__');
      expect(setup.communities.single.name, 'Canada');
      expect(setup.occupation, 'Designer');
    },
  );
  test(
    'profile without a mobile does not display a bare country code',
    () async {
      adapter.mobile = '';
      final setup = (await repository.getSetup()).getOrElse(
        () => fail('setup'),
      );
      expect(setup.mobile, isEmpty);
    },
  );
  const membership = CommunityMembershipInput(
    nationalityId: 'United Arab Emirates',
    communityId: '3',
  );
  test('profile refresh errors do not undo a confirmed join', () async {
    await repository.getSetup();
    adapter.requests.clear();
    adapter.failingPath = 'profile';
    adapter.status = 503;
    expect((await repository.join(membership)).isRight(), isTrue);
    expect(adapter.requests.map((r) => r.path), [
      'user-community/join',
      'profile',
    ]);
  });
  test('rejects acknowledgements for another member or community', () async {
    await repository.getSetup();
    adapter.joinedCommunity = 4;
    expect((await repository.join(membership)).isLeft(), isTrue);
    adapter.joinedCommunity = 3;
    adapter.joinedUser = 102;
    expect((await repository.join(membership)).isLeft(), isTrue);
  });
  for (final community in ['3', '__default__']) {
    test(
      'join $community sends exact multipart fields and refreshes profile',
      () async {
        await repository.getSetup();
        final nationality = community == '3'
            ? 'United Arab Emirates'
            : 'Canada';
        if (community == '__default__') {
          await repository.getCommunities(nationality);
        }
        adapter.requests.clear();
        final result = await repository.join(
          CommunityMembershipInput(
            nationalityId: nationality,
            communityId: community,
            occupation: 'Designer',
          ),
        );
        expect(result.isRight(), isTrue);
        expect(adapter.requests.map((o) => o.path), [
          'user-community/join',
          'profile',
        ]);
        final form = adapter.requests.first.data as FormData;
        expect(Map.fromEntries(form.fields), {
          'nationality': nationality,
          if (community == '3') 'social_community_id': '3',
          'job_title': 'Designer',
        });
        expect(form.files, isEmpty);
      },
    );
  }
  test(
    'photo is a real optional upload; contact information is not submitted',
    () async {
      await repository.getSetup();
      adapter.requests.clear();
      final photo = ProfilePhotoUpload(
        name: 'profile.png',
        bytes: Uint8List.fromList([
          0x89,
          0x50,
          0x4e,
          0x47,
          0x0d,
          0x0a,
          0x1a,
          0x0a,
        ]),
      );
      expect(
        (await repository.join(
          const CommunityMembershipInput(
            nationalityId: 'United Arab Emirates',
            communityId: '3',
          ),
          photo: photo,
        )).isRight(),
        isTrue,
      );
      final form = adapter.requests.first.data as FormData;
      expect(form.files.single.key, 'profileImage');
      expect(form.files.single.value.filename, 'profile.png');
      expect(Map.fromEntries(form.fields).keys, isNot(contains('mobile')));
      expect(Map.fromEntries(form.fields).keys, isNot(contains('email')));
    },
  );
  test(
    'visa ISO code/demonym and unknown communities cannot be joined',
    () async {
      await repository.getSetup();
      adapter.requests.clear();
      for (final nation in ['AE', 'Emirati']) {
        expect(
          (await repository.join(
            CommunityMembershipInput(nationalityId: nation, communityId: '3'),
          )).isLeft(),
          isTrue,
        );
      }
      expect(
        (await repository.join(
          const CommunityMembershipInput(
            nationalityId: 'United Arab Emirates',
            communityId: '999',
          ),
        )).isLeft(),
        isTrue,
      );
      expect(adapter.requests, isEmpty);
    },
  );
  for (final status in [401, 422, 500]) {
    test('join $status is not reported as membership success', () async {
      bloc.add(CommunityRequested());
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      adapter.failingPath = 'user-community/join';
      adapter.status = status;
      adapter.failureBody = {
        'message': 'Join failed',
        if (status == 422)
          'errors': {
            'social_community_id': ['Invalid community'],
          },
      };
      bloc.add(
        CommunityJoinRequested(
          const CommunityMembershipInput(
            nationalityId: 'United Arab Emirates',
            communityId: '3',
          ),
        ),
      );
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      expect(bloc.state, isA<CommunityFailure>());
      expect(bloc.state.data?.joined, isNot(true));
      if (status == 401) expect(await storage.read(), isNull);
    });
  }
  test(
    'nationality lookup failure removes stale community choice but retains occupation',
    () async {
      bloc.add(CommunityRequested());
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      adapter.failingPath = 'user-community/communities';
      adapter.status = 422;
      adapter.failureBody = {'message': 'Invalid nationality'};
      bloc.add(CommunityNationalitySelected('Canada', occupation: 'Designer'));
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      expect(bloc.state, isA<CommunityFailure>());
      expect(bloc.state.data!.setup.communityId, isNull);
      expect(bloc.state.data!.setup.communities, isEmpty);
      expect(bloc.state.data!.setup.occupation, 'Designer');
      adapter.failingPath = null;
      bloc.add(CommunityNationalitySelected('Canada', occupation: 'Designer'));
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      expect(bloc.state, isA<CommunitySuccessful>());
    },
  );
  test(
    'missing profile nationality does not use visa_nationality as community country',
    () async {
      adapter.nationality = '';
      final setup = (await repository.getSetup()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(setup.nationalityId, isNull);
      expect(setup.communities, isEmpty);
      expect(
        adapter.requests.any((o) => o.path.endsWith('communities')),
        isFalse,
      );
    },
  );
  test(
    'stale join cannot update a new login and does not refetch new-user profile',
    () async {
      bloc.add(CommunityRequested());
      await bloc.stream.firstWhere(
        (s) => s is CommunitySuccessful || s is CommunityFailure,
      );
      adapter.requests.clear();
      adapter.pendingJoin = Completer<void>();
      bloc.add(
        CommunityJoinRequested(
          const CommunityMembershipInput(
            nationalityId: 'United Arab Emirates',
            communityId: '3',
          ),
        ),
      );
      while (adapter.requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      await auth.signIn(const SessionTokens(accessToken: 'new-session'));
      adapter.pendingJoin!.complete();
      await pumpEventQueue();
      expect(bloc.state, isA<CommunityFailure>());
      expect(adapter.requests.length, 1);
    },
  );
}
