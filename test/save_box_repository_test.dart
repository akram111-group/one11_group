import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/safety_box/data/datasources/save_box_remote_datasource.dart';
import 'package:one11_group/features/safety_box/data/repositories/save_box_repository_impl.dart';

final class TestFile extends PlatformFile {
  TestFile({required this.name, required this.bytes});
  @override
  final String name;
  final Uint8List bytes;
  @override
  Uri get uri => Uri.dataFromBytes(bytes);
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int lengthSync() => bytes.length;
  @override
  Future<int> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class Config implements Configuration {
  @override
  String get baseUrl => 'https://api.test/api/';
}

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  Object? response;
  Completer<void>? pending;
  final files = [
    {'id': 12, 'file': 'user-files/101/document.pdf'},
  ];
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(o);
    if (pending != null) await pending!.future;
    if (o.path == 'download-file') {
      return ResponseBody.fromBytes(
        [37, 80, 68, 70, 45],
        status,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    }
    final body =
        response ??
        (o.path == 'user-files'
            ? files
            : o.path == 'pin-reset'
            ? {'message': 'Verification email sent.', 'data': null}
            : {
                'message': 'Success',
                'files': o.path.endsWith('delete') ? [] : files,
              });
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Adapter adapter;
  late AuthBloc auth;
  late TokenStorage storage;
  late SaveBoxRepositoryImpl repository;
  late Dio dio;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(const SessionTokens(accessToken: 'save-box-test-token'));
    adapter = Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, Config().baseUrl));
    repository = SaveBoxRepositoryImpl(
      SaveBoxRemoteDataSource(dio, Config()),
      auth,
      dio,
    );
  });
  tearDown(() async {
    repository.lock();
    await auth.close();
    dio.close();
  });
  test('open sends secure four-digit string and decodes bare list', () async {
    final files = (await repository.open(
      SafetyBoxPin('0123'),
    )).fold((failure) => fail('$failure'), (value) => value);
    expect(files.single.name, 'document.pdf');
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.data, {'pin': '0123'});
    expect(request.headers['Authorization'], 'Bearer save-box-test-token');
  });
  test(
    'locked upload/delete cannot call APIs that omit server PIN enforcement',
    () async {
      expect(
        (await repository.upload(
          TestFile(name: 'a.pdf', bytes: Uint8List(1)),
        )).isLeft(),
        isTrue,
      );
      expect((await repository.delete(12)).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    },
  );
  test(
    'upload sends one file and replaces list; delete sends only returned ID',
    () async {
      await repository.open(SafetyBoxPin('0123'));
      final upload = await repository.upload(
        TestFile(name: 'a.pdf', bytes: Uint8List.fromList([1, 2])),
      );
      expect(upload.isRight(), isTrue);
      final request = adapter.requests.last;
      expect(request.path, 'user-files/upload');
      final form = request.data as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'a.pdf');
      expect(form.fields, isEmpty);
      expect((await repository.delete(999)).isLeft(), isTrue);
      expect(adapter.requests.length, 2);
      final result = await repository.delete(12);
      expect(
        result.fold((failure) => fail('$failure'), (value) => value),
        isEmpty,
      );
      expect(adapter.requests.last.data, {'id': 12});
    },
  );
  test('oversize/empty upload is rejected locally', () async {
    await repository.open(SafetyBoxPin('0123'));
    for (final size in [0, SaveBoxRepositoryImpl.maxBytes]) {
      expect(
        (await repository.upload(
          TestFile(name: 'x.pdf', bytes: Uint8List(size)),
        )).isLeft(),
        isTrue,
      );
    }
    expect(adapter.requests.length, 1);
  });
  test(
    'PIN reset is authenticated GET without body; reset request does not unlock files',
    () async {
      expect((await repository.requestPinReset()).isRight(), isTrue);
      final request = adapter.requests.single;
      expect(request.path, 'pin-reset');
      expect(request.method, 'GET');
      expect(request.data, isNull);
      expect((await repository.delete(12)).isLeft(), isTrue);
      expect(adapter.requests.length, 1);
    },
  );
  for (final status in [400, 403, 413, 429, 500]) {
    test('open $status stays locked and preserves login except 401', () async {
      adapter.status = status;
      adapter.response = {'error': 'Invalid PIN'};
      expect((await repository.open(SafetyBoxPin('0123'))).isLeft(), isTrue);
      expect((await repository.delete(12)).isLeft(), isTrue);
      expect(auth.state, AuthStatus.authenticated);
      expect(adapter.requests.length, 1);
    });
  }
  test('401 expires stored session and prevents file mutations', () async {
    adapter.status = 401;
    adapter.response = {'message': 'Unauthenticated.'};
    expect((await repository.open(SafetyBoxPin('0123'))).isLeft(), isTrue);
    expect(await storage.read(), isNull);
    expect((await repository.delete(12)).isLeft(), isTrue);
  });
  test(
    'wrapped listing cannot substitute for successful PIN response',
    () async {
      adapter.response = {'files': adapter.files};
      expect((await repository.open(SafetyBoxPin('0123'))).isLeft(), isTrue);
      expect((await repository.delete(12)).isLeft(), isTrue);
    },
  );
  test('lock while opening invalidates the late result', () async {
    adapter.pending = Completer<void>();
    final request = repository.open(SafetyBoxPin('0123'));
    while (adapter.requests.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    repository.lock();
    adapter.pending!.complete();
    expect((await request).isLeft(), isTrue);
    expect((await repository.delete(12)).isLeft(), isTrue);
  });
  test('new login cannot reuse the old unlocked list', () async {
    await repository.open(SafetyBoxPin('0123'));
    await auth.signIn(const SessionTokens(accessToken: 'new-session'));
    expect((await repository.delete(12)).isLeft(), isTrue);
    expect(adapter.requests.length, 1);
  });
  test(
    'download uses the unlocked path, including server suffix, without credentials',
    () async {
      const path = 'user-files/101/Passport_2026-07-01_10-00-00.pdf';
      adapter.files.first.addAll({
        'file': path,
        'user_id': 101,
        'created_at': '2026-07-01T10:00:00Z',
        'size_bytes': 512,
      });
      expect((await repository.download(12)).isLeft(), isTrue);
      final list = (await repository.open(
        SafetyBoxPin('0123'),
      )).getOrElse(() => []);
      expect(list.single.name, 'Passport.pdf');
      expect(list.single.createdAt?.toUtc().year, 2026);
      expect(list.single.size, 512);
      expect((await repository.download(99)).isLeft(), isTrue);
      final bytes = await repository.download(12);
      expect(bytes.getOrElse(() => Uint8List(0)), [37, 80, 68, 70, 45]);
      final request = adapter.requests.last;
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/download-file');
      expect(request.queryParameters, {'file': path});
      expect(request.headers.containsKey('Authorization'), isFalse);
      repository.lock();
      expect((await repository.download(12)).isLeft(), isTrue);
      expect(adapter.requests.length, 2);
    },
  );
  test(
    'files outside the declared owner folder and unsafe paths never request bytes',
    () async {
      for (final path in [
        'user-files/102/Other.pdf',
        'user-files/101/../other',
        'https://example.com/other.pdf',
        'user-files/101/%2E%2E',
      ]) {
        adapter.files.first.addAll({'file': path, 'user_id': 101});
        await repository.open(SafetyBoxPin('0123'));
        expect((await repository.download(12)).isLeft(), isTrue);
      }
      expect(adapter.requests.where((r) => r.method == 'GET'), isEmpty);
    },
  );
  test(
    'lock cancels a download even when the server eventually succeeds',
    () async {
      await repository.open(SafetyBoxPin('0123'));
      adapter.pending = Completer<void>();
      final result = repository.download(12);
      while (adapter.requests.length < 2) {
        await Future<void>.delayed(Duration.zero);
      }
      repository.lock();
      adapter.pending!.complete();
      expect((await result).isLeft(), isTrue);
    },
  );
}
