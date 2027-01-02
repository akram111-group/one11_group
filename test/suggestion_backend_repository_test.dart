import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/suggestion/data/datasources/suggestion_remote_datasource.dart';
import 'package:one11_group/features/suggestion/data/repositories/suggestion_repository_impl.dart';
import 'package:one11_group/features/suggestion/domain/entities/suggestion.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Dio dio;
  late ContentFixtureAdapter adapter;
  late SuggestionRepositoryImpl repository;
  final configuration = ContentFixtureConfiguration();
  const suggestion = Suggestion(
    firstName: ' Visitor ',
    email: ' visitor@example.com ',
    message: ' Please add search filters. ',
    mobile: '+971 (50) 123-4567',
  );
  setUp(() {
    adapter = ContentFixtureAdapter();
    dio = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    repository = SuggestionRepositoryImpl(
      SuggestionRemoteDataSource(dio, configuration),
    );
  });
  tearDown(() => dio.close(force: true));
  Map<String, dynamic> sent() {
    final data = adapter.requests.last.data;
    return data is String
        ? jsonDecode(data) as Map<String, dynamic>
        : Map<String, dynamic>.from(data as Map);
  }

  test(
    '201 acknowledgement sends only mapped fields and normalizes mobile digits',
    () async {
      expect((await repository.send(suggestion)).isRight(), isTrue);
      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, 'submit-suggestion');
      expect(sent(), {
        'name': 'Visitor',
        'email': 'visitor@example.com',
        'body': 'Please add search filters.',
        'mobile': '971501234567',
      });
      expect(adapter.requests.single.headers['Accept'], 'application/json');
    },
  );
  test('optional blank mobile is omitted', () async {
    expect(
      (await repository.send(
        const Suggestion(
          firstName: 'Visitor',
          email: 'visitor@example.com',
          message: 'Suggestion',
          mobile: ' ',
        ),
      )).isRight(),
      isTrue,
    );
    expect(sent().containsKey('mobile'), isFalse);
  });
  test(
    'public submission does not attach or clear an existing private token',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthBloc(storage: storage);
      addTearDown(auth.close);
      await auth.signIn(const SessionTokens(accessToken: 'fixture-private'));
      dio.interceptors.add(
        AuthInterceptor(storage, auth, configuration.baseUrl),
      );
      await repository.send(suggestion);
      expect(
        adapter.requests.single.headers.keys.any(
          (k) => k.toLowerCase() == 'authorization',
        ),
        isFalse,
      );
      expect(auth.state, AuthStatus.authenticated);
    },
  );
  test('422 preserves the backend email error', () async {
    adapter.suggestionStatus = 422;
    final result = await repository.send(suggestion);
    final failure =
        result.fold((f) => f, (_) => throw StateError('Unexpected success'))
            as ServerFailure;
    expect(failure.statusCode, 422);
    expect(failure.fieldErrors['email'], [
      'The email field must be a valid email address.',
    ]);
  });
  for (final status in [200, 202, 204, 400, 429, 500, 503]) {
    test('HTTP $status never reports successful submission', () async {
      adapter.suggestionStatus = status;
      expect((await repository.send(suggestion)).isLeft(), isTrue);
      expect(adapter.requests, hasLength(1));
    });
  }
  for (final payload in [
    null,
    {},
    {'message': 'OK', 'data': null},
    {
      'message': 'OK',
      'data': {'id': 0},
    },
    {
      'message': 'OK',
      'data': {'id': '10'},
    },
    {
      'message': '',
      'data': {'id': 10},
    },
  ]) {
    test('malformed 201 acknowledgement fails: $payload', () async {
      adapter.handler = (_) async =>
          ContentFixtureAdapter.json(payload, status: 201);
      expect((await repository.send(suggestion)).isLeft(), isTrue);
    });
  }
  test('invalid input is rejected before HTTP', () async {
    for (final value in [
      const Suggestion(firstName: ' ', email: 'v@example.com', message: 'Text'),
      const Suggestion(firstName: 'V', email: '', message: 'Text'),
      const Suggestion(firstName: 'V', email: 'v@example.com', message: ' '),
      const Suggestion(
        firstName: 'V',
        email: 'v@example.com',
        message: 'Text',
        mobile: 'abc',
      ),
    ]) {
      expect((await repository.send(value)).isLeft(), isTrue);
    }
    expect(adapter.requests, isEmpty);
  });
}
