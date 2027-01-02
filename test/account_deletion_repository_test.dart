import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/data/datasources/profile_remote_datasource.dart';
import 'package:one11_group/features/account/data/repositories/account_deletion_repository_impl.dart';
import 'package:one11_group/features/account/domain/repositories/account_deletion_repository.dart';
import 'package:one11_group/features/account/presentation/blocs/delete_account/delete_account_bloc.dart';

class _Config implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class _Storage extends TokenStorage {
  _Storage() : super(const FlutterSecureStorage());
  bool failClear = false;
  bool holdNextRead = false;
  final readStarted = Completer<void>(), releaseRead = Completer<void>();
  @override
  Future<SessionTokens?> read() async {
    final tokens = await super.read();
    if (holdNextRead) {
      holdNextRead = false;
      readStarted.complete();
      await releaseRead.future;
    }
    return tokens;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw Exception('Synthetic storage failure');
    await super.clear();
  }
}

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? profile = {
    'message': '',
    'data': {'id': 101},
  };
  Object? deletion = {'message': 'Successfully deleted!', 'data': null};
  int profileStatus = 200, deleteStatus = 200;
  DioExceptionType? error;
  Completer<void>? profilePending, deletePending;
  void Function()? afterProfile;
  final profileStarted = Completer<void>(), deleteStarted = Completer<void>();
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    final isProfile = o.path == 'profile';
    final started = isProfile ? profileStarted : deleteStarted;
    if (!started.isCompleted) started.complete();
    final pending = isProfile ? profilePending : deletePending;
    if (pending != null) await pending.future;
    if (!isProfile && error != null) {
      throw DioException(requestOptions: o, type: error!);
    }
    if (isProfile) afterProfile?.call();
    return ResponseBody.fromString(
      jsonEncode(isProfile ? profile : deletion),
      isProfile ? profileStatus : deleteStatus,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Deletion implements AccountDeletionRepository {
  int calls = 0;
  Completer<void>? pending;
  @override
  Future<Either<Failure, Unit>> deleteOwnAccount() async {
    calls++;
    if (pending != null) await pending!.future;
    return const Right(unit);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Storage storage;
  late AuthBloc auth;
  late Dio dio;
  late _Adapter adapter;
  late AccountDeletionRepositoryImpl repo;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = _Storage();
    auth = AuthBloc(storage: storage);
    await auth.signIn(
      const SessionTokens(accessToken: 'delete-fixture-session'),
    );
    adapter = _Adapter();
    dio =
        Dio(
            BaseOptions(
              baseUrl: _Config().baseUrl,
              headers: {'Accept': 'application/json'},
              followRedirects: false,
            ),
          )
          ..httpClientAdapter = adapter
          ..interceptors.add(AuthInterceptor(storage, auth, _Config().baseUrl));
    repo = AccountDeletionRepositoryImpl(
      ProfileRemoteDataSource(dio, _Config()),
      auth,
    );
  });
  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });
  test(
    'only fresh current profile ID is deleted with Bearer and no body/force route',
    () async {
      expect((await repo.deleteOwnAccount()).isRight(), isTrue);
      expect(adapter.requests.map((o) => '${o.method} ${o.path}'), [
        'GET profile',
        'DELETE users/101',
      ]);
      final request = adapter.requests.last;
      expect(request.data, isNull);
      expect(request.queryParameters, isEmpty);
      for (final o in adapter.requests) {
        expect(o.headers['Authorization'], 'Bearer delete-fixture-session');
        expect(o.headers['Accept'], 'application/json');
        expect(o.headers['Cookie'], isNull);
      }
      // Remote repository does not prematurely clear storage; coordinator does.
      expect((await storage.read())!.accessToken, 'delete-fixture-session');
    },
  );
  test('already-deleted success is accepted', () async {
    adapter.deletion = {'message': 'User is already deleted.', 'data': null};
    expect((await repo.deleteOwnAccount()).isRight(), isTrue);
  });
  test('guest never reads profile or deletes', () async {
    await auth.signOut();
    expect((await repo.deleteOwnAccount()).isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
  });
  for (final id in [null, 0, -1, '101', 1.5, true]) {
    test('invalid profile id $id prevents DELETE', () async {
      adapter.profile = {
        'message': '',
        'data': {'id': id},
      };
      expect((await repo.deleteOwnAccount()).isLeft(), isTrue);
      expect(adapter.requests.map((o) => o.method), ['GET']);
    });
  }
  for (final response in [
    null,
    [],
    {'message': '', 'data': null},
    {
      'message': '',
      'data': {'id': 101},
      'errors': 'business rejection',
    },
  ]) {
    test(
      'invalid profile envelope prevents DELETE ${response.toString().length}',
      () async {
        adapter.profile = response;
        expect((await repo.deleteOwnAccount()).isLeft(), isTrue);
        expect(adapter.requests, hasLength(1));
      },
    );
  }
  for (final status in [401, 403, 404, 422, 429, 500]) {
    test('HTTP $status does not claim deletion or retry', () async {
      adapter.deleteStatus = status;
      adapter.deletion = {'message': 'Synthetic failure'};
      final result = await repo.deleteOwnAccount();
      expect(result.isLeft(), isTrue);
      result.fold((f) {
        expect((f as ServerFailure).statusCode, status);
        if (status == 500) expect(f.message, isNull);
      }, (_) => fail('Expected failure'));
      expect(adapter.requests, hasLength(2));
      expect(
        auth.state,
        status == 401 ? AuthStatus.unauthenticated : AuthStatus.authenticated,
      );
    });
  }
  for (final body in [
    null,
    [],
    {'message': '', 'data': null},
    {'message': 'Deleted', 'data': {}},
    {'message': 'Deleted', 'data': null, 'errors': 'failure'},
  ]) {
    test(
      'malformed delete success preserves session ${body.toString().length}',
      () async {
        adapter.deletion = body;
        expect((await repo.deleteOwnAccount()).isLeft(), isTrue);
        expect(auth.state, AuthStatus.authenticated);
      },
    );
  }
  test('timeout is surfaced without automatic destructive retry', () async {
    adapter.error = DioExceptionType.receiveTimeout;
    expect((await repo.deleteOwnAccount()).isLeft(), isTrue);
    expect(adapter.requests.where((r) => r.method == 'DELETE'), hasLength(1));
  });
  test('session changes while profile loads prevent DELETE', () async {
    adapter.profilePending = Completer<void>();
    final request = repo.deleteOwnAccount();
    await adapter.profileStarted.future;
    await auth.signIn(const SessionTokens(accessToken: 'new-session'));
    adapter.profilePending!.complete();
    expect((await request).isLeft(), isTrue);
    expect(adapter.requests, hasLength(1));
    expect((await storage.read())!.accessToken, 'new-session');
  });
  test('coordinator clears secure storage only after server success', () async {
    final bloc = DeleteAccountBloc(accountDeletionRepository: repo, auth: auth);
    addTearDown(bloc.close);
    bloc.add(DeleteAccountRequested());
    await bloc.stream.firstWhere(
      (s) => s is DeleteAccountSuccessful || s is DeleteAccountFailure,
    );
    expect(bloc.state, isA<DeleteAccountSuccessful>());
    expect(await storage.read(), isNull);
    expect(auth.state, AuthStatus.unauthenticated);
  });
  test(
    'session change during DELETE credential preparation cancels before HTTP',
    () async {
      adapter.afterProfile = () => storage.holdNextRead = true;
      final request = repo.deleteOwnAccount();
      await storage.readStarted.future;
      await auth.signIn(const SessionTokens(accessToken: 'new-session'));
      storage.releaseRead.complete();
      expect((await request).isLeft(), isTrue);
      expect(adapter.requests.map((r) => r.method), ['GET']);
      expect((await storage.read())!.accessToken, 'new-session');
    },
  );
  test('coordinator preserves a session after remote failure', () async {
    adapter.deleteStatus = 403;
    final bloc = DeleteAccountBloc(accountDeletionRepository: repo, auth: auth);
    addTearDown(bloc.close);
    bloc.add(DeleteAccountRequested());
    await bloc.stream.firstWhere(
      (s) => s is DeleteAccountSuccessful || s is DeleteAccountFailure,
    );
    expect(bloc.state, isA<DeleteAccountFailure>());
    expect(auth.state, AuthStatus.authenticated);
    expect(await storage.read(), isNotNull);
  });
  test(
    'storage failure retries local cleanup without deleting again',
    () async {
      final remote = _Deletion();
      final bloc = DeleteAccountBloc(
        accountDeletionRepository: remote,
        auth: auth,
      );
      addTearDown(bloc.close);
      storage.failClear = true;
      bloc.add(DeleteAccountRequested());
      await bloc.stream.firstWhere(
        (s) => s is DeleteAccountSuccessful || s is DeleteAccountFailure,
      );
      expect(bloc.cleanupPending, isTrue);
      expect(bloc.state.failure, isA<CacheFailure>());
      storage.failClear = false;
      bloc.add(DeleteAccountRequested());
      await bloc.stream.firstWhere(
        (s) => s is DeleteAccountSuccessful || s is DeleteAccountFailure,
      );
      expect(remote.calls, 1);
      expect(bloc.state, isA<DeleteAccountSuccessful>());
      expect(await storage.read(), isNull);
    },
  );
  test('confirmation and cleanup never target a newer session', () async {
    final remote = _Deletion();
    final bloc = DeleteAccountBloc(
      accountDeletionRepository: remote,
      auth: auth,
    );
    addTearDown(bloc.close);
    await auth.signIn(const SessionTokens(accessToken: 'new-session'));
    bloc.add(DeleteAccountRequested());
    await bloc.stream.firstWhere(
      (s) => s is DeleteAccountSuccessful || s is DeleteAccountFailure,
    );
    expect(remote.calls, 0);
    expect((await storage.read())!.accessToken, 'new-session');
  });
  test(
    'new login during DELETE is not cleared and duplicate tap is blocked',
    () async {
      adapter.deletePending = Completer<void>();
      final bloc = DeleteAccountBloc(
        accountDeletionRepository: repo,
        auth: auth,
      );
      addTearDown(bloc.close);
      bloc.add(DeleteAccountRequested());
      await adapter.deleteStarted.future;
      bloc.add(DeleteAccountRequested());
      await pumpEventQueue();
      await auth.signIn(const SessionTokens(accessToken: 'new-session'));
      adapter.deletePending!.complete();
      await pumpEventQueue();
      expect(adapter.requests.where((r) => r.method == 'DELETE'), hasLength(1));
      expect((await storage.read())!.accessToken, 'new-session');
      expect(bloc.state, isA<DeleteAccountFailure>());
    },
  );
}
