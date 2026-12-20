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
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/blocs/request/request_cubit.dart';
import 'package:one11_group/features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'package:one11_group/features/auth/data/repositories/logout_repository_impl.dart';
import 'package:one11_group/features/auth/presentation/blocs/logout_cubit.dart';
import '../integration_test/fixtures/logout_fixture.dart';

class _Config implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class _Adapter implements HttpClientAdapter {
  int status = 200;
  Object? body = {'message': 'Successfully logged out!', 'data': null};
  DioExceptionType? error;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (error != null) {
      throw DioException(requestOptions: options, type: error!);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FailingClearStorage extends TokenStorage {
  _FailingClearStorage() : super(const FlutterSecureStorage());
  @override
  Future<void> clear() async =>
      throw Exception('Keychain temporarily unavailable');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TokenStorage storage;
  late AuthCubit auth;
  late Dio dio;
  late _Adapter adapter;
  late LogoutCubit cubit;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthCubit(storage);
    await auth.signIn(const SessionTokens(accessToken: 'logout-test-token'));
    adapter = _Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: _Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, _Config().baseUrl));
    cubit = LogoutCubit(
      LogoutRepositoryImpl(AuthRemoteDataSourceImpl(dio, _Config())),
      auth,
    );
  });
  tearDown(() async {
    await cubit.close();
    await auth.close();
    dio.close();
  });

  test(
    'GET logout sends Bearer and Accept without body/query, then clears session',
    () async {
      await cubit.logout();
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'https://app111.mutant.ae/api/logout');
      expect(request.headers['Authorization'], 'Bearer logout-test-token');
      expect(request.headers['Accept'], 'application/json');
      expect(request.data, isNull);
      expect(request.queryParameters, isEmpty);
      expect(cubit.state.status, RequestStatus.success);
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
    },
  );

  test('401 is already signed out and clears the local token', () async {
    adapter.status = 401;
    adapter.body = {'message': 'Unauthenticated.'};
    await cubit.logout();
    expect(cubit.state.status, RequestStatus.success);
    expect(auth.state, AuthStatus.unauthenticated);
    expect(await storage.read(), isNull);
  });

  test(
    'no token completes locally without sending an unauthenticated request',
    () async {
      await auth.signOut();
      await cubit.logout();
      expect(adapter.requests, isEmpty);
      expect(cubit.state.status, RequestStatus.success);
      expect(await storage.read(), isNull);
    },
  );

  for (final status in [403, 429, 500]) {
    test(
      '$status clears locally and retains a remote failure for the UI',
      () async {
        adapter.status = status;
        adapter.body = {'message': 'Failed'};
        await cubit.logout();
        expect(cubit.state.status, RequestStatus.failure);
        expect(cubit.state.failure, isA<ServerFailure>());
        expect(auth.state, AuthStatus.unauthenticated);
        expect(await storage.read(), isNull);
      },
    );
  }

  for (final error in [
    DioExceptionType.connectionError,
    DioExceptionType.receiveTimeout,
  ]) {
    test('$error still clears the local session', () async {
      adapter.error = error;
      await cubit.logout();
      expect(cubit.state.status, RequestStatus.failure);
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
    });
  }

  for (final body in [
    null,
    <String, dynamic>{},
    {
      'message': 'Success',
      'data': {'token': 'unexpected'},
    },
  ]) {
    test(
      'malformed logout response $body is reported after local cleanup',
      () async {
        adapter.body = body;
        await cubit.logout();
        expect(cubit.state.status, RequestStatus.failure);
        expect(await storage.read(), isNull);
      },
    );
  }

  test(
    'duplicate logout shares one pending action and cannot clear a newer login',
    () async {
      final result = Completer<Either<Failure, Unit>>();
      final repository = LogoutFixture()..pending = result.future;
      final pendingCubit = LogoutCubit(repository, auth);
      addTearDown(pendingCubit.close);
      final request = pendingCubit.logout();
      await pendingCubit.logout();
      expect(repository.calls, 1);
      await auth.signIn(const SessionTokens(accessToken: 'newer-session'));
      result.complete(const Right(unit));
      await request;
      expect(pendingCubit.state.status, RequestStatus.failure);
      expect(auth.state, AuthStatus.authenticated);
      expect((await storage.read())!.accessToken, 'newer-session');
    },
  );

  test(
    'secure-storage deletion failure does not report successful logout',
    () async {
      final failingStorage = _FailingClearStorage();
      final failingAuth = AuthCubit(failingStorage);
      await failingAuth.restore();
      final failedCubit = LogoutCubit(LogoutFixture(), failingAuth);
      addTearDown(failingAuth.close);
      addTearDown(failedCubit.close);
      await failedCubit.logout();
      expect(failedCubit.state.failure, isA<CacheFailure>());
      expect(failingAuth.state, AuthStatus.authenticated);
      expect(await failingStorage.read(), isNotNull);
    },
  );
}
