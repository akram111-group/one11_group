import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';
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
import 'package:one11_group/features/visa/data/repositories/visa_nationality_repository_impl.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/presentation/blocs/visa_selection/visa_selection_bloc.dart';
import '../integration_test/fixtures/visa_fixture.dart';

class Config implements Configuration {
  @override
  String get baseUrl => 'https://api.test/api/';
}

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  String? saved = 'IN';
  Object? body;
  Completer<void>? pending;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(o);
    if (pending != null) await pending!.future;
    if (o.method == 'POST' && status == 200 && body == null) {
      saved = (o.data as Map)['nationality'] as String;
    }
    final response =
        body ??
        (o.method == 'GET'
            ? {
                'message': '',
                'data': {'visa_nationality': saved},
              }
            : {
                'message': 'Nationality has been successfully updated!',
                'data': {'visa_nationality': (o.data as Map)['nationality']},
              });
    return ResponseBody.fromString(
      jsonEncode(response),
      status,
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
  late VisaNationalityRepositoryImpl repository;
  late VisaSelectionBloc bloc;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(const SessionTokens(accessToken: 'visa-test-token'));
    adapter = Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, Config().baseUrl));
    repository = VisaNationalityRepositoryImpl(
      ProfileRemoteDataSource(dio, Config()),
      auth,
    );
    bloc = VisaSelectionBloc(
      visaRepository: VisaFixture(),
      nationality: repository,
      auth: auth,
    );
  });
  tearDown(() async {
    await bloc.close();
    await auth.close();
    dio.close();
  });
  test(
    'loads saved passport from profile and saves lowercase as uppercase JSON only',
    () async {
      bloc.add(VisaSelectionRequested());
      await bloc.stream.firstWhere(
        (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
      );
      expect(bloc.state.data!.selection.passportId, 'IN');
      expect((await repository.save('ae')).getOrElse(() => 'failure'), 'AE');
      final request = adapter.requests.last;
      expect(
        request.uri.toString(),
        'https://api.test/api/profile/nationality',
      );
      expect(request.method, 'POST');
      expect(request.data, {'nationality': 'AE'});
      expect(request.headers['Authorization'], 'Bearer visa-test-token');
      expect(request.headers['Accept'], 'application/json');
      expect(request.contentType, contains('application/json'));
    },
  );
  test(
    'guest changes remain local and issue no authenticated API calls',
    () async {
      await auth.signOut();
      bloc.add(VisaSelectionRequested());
      await bloc.stream.firstWhere(
        (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
      );
      bloc.add(VisaCountrySelected(VisaField.passport, 'IN'));
      await pumpEventQueue();
      expect(bloc.state.data!.selection.passportId, 'IN');
      expect(adapter.requests, isEmpty);
      expect(bloc.savedNationality, isFalse);
    },
  );
  test(
    'authenticated passport selection saves; destination and residency remain local',
    () async {
      bloc.add(VisaSelectionRequested());
      await bloc.stream.firstWhere(
        (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
      );
      adapter.requests.clear();
      bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
      await pumpEventQueue();
      expect(bloc.state.data!.selection.passportId, 'GB');
      expect(bloc.savedNationality, isTrue);
      bloc.add(VisaCountrySelected(VisaField.destination, 'QA'));
      await pumpEventQueue();
      bloc.add(VisaCountrySelected(VisaField.residency, 'AE'));
      await pumpEventQueue();
      expect(adapter.requests.length, 1);
    },
  );
  for (final value in [null, '', 'ZZ']) {
    test(
      'only a missing or blank saved nationality defaults to UAE ($value)',
      () async {
        adapter.saved = value;
        bloc.add(VisaSelectionRequested());
        await bloc.stream.firstWhere(
          (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
        );
        expect(
          bloc.state.data!.selection.passportId,
          value == 'ZZ' ? null : 'AE',
        );
        expect(adapter.requests.single.method, 'GET');
        expect(bloc.savedNationality, isFalse);
      },
    );
  }
  for (final code in ['', 'United Arab Emirates', '123']) {
    test('invalid nationality $code fails before HTTP', () async {
      expect((await repository.save(code)).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    });
  }
  for (final status in [422, 500]) {
    test(
      'failed save $status retains the previous passport and allows retry',
      () async {
        bloc.add(VisaSelectionRequested());
        await bloc.stream.firstWhere(
          (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
        );
        adapter.status = status;
        adapter.body = {
          'message': 'Check nationality',
          if (status == 422)
            'errors': {
              'nationality': ['Check nationality'],
            },
        };
        bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
        await pumpEventQueue();
        expect(bloc.state, isA<VisaSelectionFailure>());
        expect(bloc.state.data!.selection.passportId, 'IN');
        expect((bloc.state.failure as ServerFailure).statusCode, status);
        adapter.status = 200;
        adapter.body = null;
        bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
        await pumpEventQueue();
        expect(bloc.state.data!.selection.passportId, 'GB');
      },
    );
  }
  test('malformed success cannot replace passport selection', () async {
    bloc.add(VisaSelectionRequested());
    await bloc.stream.firstWhere(
      (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
    );
    adapter.body = {'message': 'Saved', 'data': null};
    bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
    await pumpEventQueue();
    expect(bloc.state, isA<VisaSelectionFailure>());
    expect(bloc.state.data!.selection.passportId, 'IN');
  });
  test('401 expires the matching session', () async {
    adapter.status = 401;
    adapter.body = {'message': 'Unauthenticated.'};
    expect((await repository.save('AE')).isLeft(), isTrue);
    expect(await storage.read(), isNull);
  });
  test(
    'session change during save cannot update a different account selection',
    () async {
      bloc.add(VisaSelectionRequested());
      await bloc.stream.firstWhere(
        (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
      );
      adapter.requests.clear();
      adapter.pending = Completer<void>();
      bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
      while (adapter.requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      await auth.signIn(const SessionTokens(accessToken: 'new-account'));
      adapter.pending!.complete();
      await pumpEventQueue();
      expect(bloc.state, isA<VisaSelectionFailure>());
      expect(bloc.state.data!.selection.passportId, 'IN');
    },
  );
  test('recreated selector loads the backend-persisted passport', () async {
    bloc.add(VisaSelectionRequested());
    await bloc.stream.firstWhere(
      (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
    );
    bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
    await pumpEventQueue();
    await bloc.close();
    bloc = VisaSelectionBloc(
      visaRepository: VisaFixture(),
      nationality: repository,
      auth: auth,
    );
    bloc.add(VisaSelectionRequested());
    await bloc.stream.firstWhere(
      (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
    );
    expect(bloc.state.data!.selection.passportId, 'GB');
    expect(adapter.requests.last.method, 'GET');
  });
  test(
    'pending passport save blocks duplicate changes and keeps previous selection',
    () async {
      bloc.add(VisaSelectionRequested());
      await bloc.stream.firstWhere(
        (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
      );
      adapter.requests.clear();
      adapter.pending = Completer<void>();
      bloc.add(VisaCountrySelected(VisaField.passport, 'GB'));
      bloc.add(VisaCountrySelected(VisaField.passport, 'AE'));
      await pumpEventQueue();
      while (adapter.requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(adapter.requests.length, 1);
      expect(bloc.state.data!.selection.passportId, 'IN');
      adapter.pending!.complete();
      await pumpEventQueue();
      expect(bloc.state.data!.selection.passportId, 'GB');
    },
  );
}
