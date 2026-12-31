import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/repositories/portal_access_repository_impl.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/community/data/datasources/community_remote_datasource.dart';
import 'package:one11_group/features/community/data/repositories/community_browse_repository_impl.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';

class _Account implements AccountRepository {
  Set<String> roles = {'Client'};
  int loads = 0;
  Future<void>? pending;
  @override
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  }) async {
    loads++;
    if (pending != null) await pending;
    return Right(
      AccountOverview(
        name: 'Fixture',
        email: 'fixture@example.com',
        roles: roles,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, Object?> communityBody({
  List<Object?> joined = const [3],
  Object? active = 3,
}) => {
  'message': '',
  'data': {
    'joined_community_ids': joined,
    'active_community_id': active,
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
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AuthBloc auth;
  late TokenStorage storage;
  late _Account account;
  late PortalAccessRepositoryImpl access;
  late Dio dio;
  late ContentFixtureAdapter adapter;
  late CommunityBrowseRepositoryImpl communities;
  final configuration = ContentFixtureConfiguration();
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(const SessionTokens(accessToken: 'fixture-token'));
    account = _Account();
    access = PortalAccessRepositoryImpl(auth, account);
    adapter = ContentFixtureAdapter()
      ..handler = (_) async => ContentFixtureAdapter.json(communityBody());
    dio = Dio(BaseOptions(baseUrl: configuration.baseUrl))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, configuration.baseUrl));
    communities = CommunityBrowseRepositoryImpl(
      CommunityRemoteDataSource(dio, configuration),
      auth,
    );
  });
  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });
  for (final role in [
    'Owner',
    'Manager',
    'Admin',
    'Client',
    'Accounts',
    'CorporateOwner',
    'CorporateManager',
    'CorporateAdmin',
    'CorporateAccounts',
    'PartnerOwner',
    'PartnerManager',
    'PartnerAdmin',
    'PartnerAccounts',
    'HR',
    'Marketing',
    'Unknown',
  ]) {
    test('screen access follows exact role lists: $role', () async {
      account.roles = {role};
      expect(
        (await access.check(PortalFeature.calendar)).isRight(),
        const {
          'Owner',
          'Manager',
          'Admin',
          'Client',
          'Accounts',
        }.contains(role),
      );
      expect(
        (await access.check(PortalFeature.support)).isRight(),
        !const {'HR', 'Marketing', 'Unknown'}.contains(role),
      );
    });
  }
  test(
    'missing roles never default to Client; guests do not fetch profiles or communities',
    () async {
      account.roles = {};
      expect((await access.check(PortalFeature.support)).isLeft(), isTrue);
      await auth.signOut();
      final before = account.loads;
      expect((await access.check(PortalFeature.calendar)).isLeft(), isTrue);
      expect(account.loads, before);
      expect((await communities.getOverview()).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    },
  );
  test('any allowed role grants access for a multi-role user', () async {
    account.roles = {'HR', 'Client'};
    expect((await access.check(PortalFeature.calendar)).isRight(), isTrue);
  });
  test('logout during profile role check cancels the old result', () async {
    final pending = Completer<void>();
    account.pending = pending.future;
    final result = access.check(PortalFeature.support);
    await Future<void>.delayed(Duration.zero);
    await auth.signOut();
    pending.complete();
    expect((await result).isLeft(), isTrue);
  });
  test(
    'community browsing parses joined/active state and uses Bearer authentication',
    () async {
      final result = (await communities.getOverview()).getOrElse(
        () => throw StateError('Failed'),
      );
      expect(result.joinedIds, {3});
      expect(result.activeId, 3);
      expect(result.hasJoined, isTrue);
      expect(result.communities.single.label(true), 'مجتمع الإمارات');
      expect(adapter.requests.single.path, 'user-community/browse');
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer fixture-token',
      );
    },
  );
  test('no memberships is a valid Join state', () async {
    adapter.handler = (_) async =>
        ContentFixtureAdapter.json(communityBody(joined: [], active: null));
    final result = (await communities.getOverview()).getOrElse(
      () => throw StateError('Failed'),
    );
    expect(result.hasJoined, isFalse);
    expect(result.activeId, isNull);
  });
  for (final bad in [
    null,
    {},
    {'joined_community_ids': null, 'communities': []},
    {
      'joined_community_ids': [-1],
      'communities': [],
    },
    {
      'joined_community_ids': ['3'],
      'communities': [],
    },
    {
      'joined_community_ids': [],
      'communities': [
        {'id': 3},
      ],
    },
  ]) {
    test('invalid community payload fails: $bad', () async {
      adapter.handler = (_) async => ContentFixtureAdapter.json({'data': bad});
      expect((await communities.getOverview()).isLeft(), isTrue);
    });
  }
  test(
    'logout during community load discards private membership data',
    () async {
      final pending = Completer<ResponseBody>();
      adapter.handler = (_) => pending.future;
      final result = communities.getOverview();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await auth.signOut();
      pending.complete(ContentFixtureAdapter.json(communityBody()));
      expect((await result).isLeft(), isTrue);
    },
  );
}
