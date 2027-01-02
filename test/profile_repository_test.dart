import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/account/data/datasources/profile_remote_datasource.dart';
import 'package:one11_group/features/account/data/repositories/account_repository_impl.dart';
import 'package:one11_group/features/account/domain/entities/personal_details.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/auth/domain/entities/dialing_country.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';

class Config implements Configuration {
  @override
  String get baseUrl => 'https://api.test/api/';
}

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  Map<String, dynamic> profile = {
    'id': 101,
    'name': 'Sample',
    'lastName': 'Client',
    'email': 'client@example.com',
    'mobile': '0501234567',
    'areaCode': '971',
    'pin': null,
    'userUaePass': null,
  };
  Object? error;
  Completer<void>? wait;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (wait != null) await wait!.future;
    if (options.path == 'create-pin') profile['pin'] = 'configured-test-only';
    final body =
        error ??
        (options.method == 'GET'
            ? {'message': '', 'data': profile}
            : {
                'message': 'Profile has been successfully updated!',
                'data': null,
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
  late Dio dio;
  late AccountRepositoryImpl repository;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(const SessionTokens(accessToken: 'profile-test-token'));
    adapter = Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, Config().baseUrl));
    repository = AccountRepositoryImpl(
      ProfileRemoteDataSource(dio, Config()),
      Config(),
      auth,
      await SharedPreferences.getInstance(),
    );
  });
  tearDown(() async {
    await auth.close();
    dio.close();
  });
  PersonalDetails details() => PersonalDetails(
    firstName: 'Edited',
    lastName: 'Client',
    dateOfBirth: DateTime(1990, 1, 31),
    email: 'changed@example.com',
    country: DialingCountry.uae,
    nationalNumber: '0501234567',
  );
  test(
    'simultaneous profile reads share one GET without caching the response',
    () async {
      adapter.wait = Completer<void>();
      final first = repository.getOverview();
      final second = repository.getPersonalDetails();
      final third = repository.getOverview();
      await pumpEventQueue();
      adapter.wait!.complete();
      expect((await first).isRight(), isTrue);
      expect((await second).isRight(), isTrue);
      expect((await third).isRight(), isTrue);
      expect(adapter.requests, hasLength(1));
      adapter.profile['name'] = 'Updated';
      expect(
        (await repository.getPersonalDetails())
            .toOption()
            .toNullable()!
            .firstName,
        'Updated',
      );
      expect(adapter.requests, hasLength(2));
    },
  );

  test(
    'notification preference defaults on and retains opt-out per account',
    () async {
      Future<bool> enabled() async => (await repository.getOverview())
          .getOrElse(() => fail('profile'))
          .notificationsEnabled;
      expect(await enabled(), isTrue);
      expect(
        (await repository.updatePreferences(notifications: false)).isRight(),
        isTrue,
      );
      expect(await enabled(), isFalse);
      adapter.profile['id'] = 102;
      expect(await enabled(), isTrue);
      adapter.profile['id'] = 101;
      expect(await enabled(), isFalse);
      expect(adapter.requests.every((r) => r.method == 'GET'), isTrue);
    },
  );
  test('a new session never joins a pending profile request', () async {
    adapter.wait = Completer<void>();
    final first = repository.getOverview();
    while (adapter.requests.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    await auth.signIn(const SessionTokens(accessToken: 'other-session'));
    final next = repository.getOverview();
    await pumpEventQueue();
    adapter.wait!.complete();
    expect((await first).isLeft(), isTrue);
    expect((await next).isRight(), isTrue);
    expect(adapter.requests, hasLength(2));
  });

  test(
    'authenticated GET accepts empty message and maps supplied fields without invented statistics',
    () async {
      final result = await repository.getOverview();
      final profile = result.fold(
        (failure) => fail('$failure'),
        (profile) => profile,
      );
      expect(profile.name, 'Sample Client');
      expect(profile.pinStatus, SafetyBoxPinStatus.notSet);
      expect(profile.overduePayments, isNull);
      expect(profile.passwordChangedMonthsAgo, isNull);
      expect(profile.verifiedWithUaePass, isFalse);
      final request = adapter.requests.single;
      expect(request.uri.toString(), 'https://api.test/api/profile');
      expect(request.headers['Authorization'], 'Bearer profile-test-token');
      expect(request.method, 'GET');
      expect(request.data, isNull);
    },
  );
  test(
    'profile reads retain leading zero and missing birthday as null',
    () async {
      final profile = (await repository.getPersonalDetails()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(profile.nationalNumber, '0501234567');
      expect(profile.dateOfBirth, isNull);
      expect(profile.country, DialingCountry.uae);
    },
  );
  test(
    'Account contact fields are independent of the profile editor country list',
    () async {
      for (final row in <(Object?, Object?, String)>[
        (null, '0501234567', '0501234567'),
        ('962', '0791234567', '+962791234567'),
        (971, 501234567, '+971501234567'),
        ('+971', '971501234567', '+971501234567'),
        ('971', '+971 50 123 4567', '+971501234567'),
        ('971', null, ''),
      ]) {
        adapter.profile['areaCode'] = row.$1;
        adapter.profile['mobile'] = row.$2;
        final profile = (await repository.getOverview()).getOrElse(
          () => fail('profile'),
        );
        expect(profile.firstName, 'Sample');
        expect(profile.email, 'client@example.com');
        expect(profile.mobile, row.$3);
      }
    },
  );
  test(
    'profile save sends exact multipart fields, omits unchanged photo, then refetches canonical data',
    () async {
      final result = await repository.savePersonalDetails(details());
      final saved = result.fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(saved.email, 'client@example.com');
      expect(adapter.requests.map((o) => o.method), ['POST', 'GET']);
      final form = adapter.requests.first.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'name': 'Edited',
        'lastName': 'Client',
        'email': 'changed@example.com',
        'areaCode': '971',
        'mobile': '0501234567',
        'dob': '1990-01-31',
      });
      expect(form.files, isEmpty);
    },
  );
  test('photo is uploaded as file under profileImage', () async {
    final photo = ProfilePhotoUpload(
      name: 'avatar.png',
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
      (await repository.savePersonalDetails(details(), photo: photo)).isRight(),
      isTrue,
    );
    final file = (adapter.requests.first.data as FormData).files.single;
    expect(file.key, 'profileImage');
    expect(file.value.filename, 'avatar.png');
    expect(file.value.length, 8);
  });
  for (final field in ['email', 'mobile']) {
    test('400 $field conflict maps to its input without refetch', () async {
      adapter.status = 400;
      adapter.error = {
        'message': 'The provided $field is linked to another user.',
        'data': 422,
      };
      final failure =
          (await repository.savePersonalDetails(
                details(),
              )).fold((value) => value, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.fieldErrors[field], isNotEmpty);
      expect(adapter.requests.length, 1);
    });
  }
  test('422 retains field validation errors', () async {
    adapter.status = 422;
    adapter.error = {
      'errors': {
        'dob': ['Invalid date'],
      },
    };
    final failure =
        (await repository.savePersonalDetails(
              details(),
            )).fold((value) => value, (_) => fail('Expected failure'))
            as ServerFailure;
    expect(failure.fieldErrors['dob'], ['Invalid date']);
  });
  test('401 clears secure session and never returns profile data', () async {
    adapter.status = 401;
    adapter.error = {'message': 'Unauthenticated.'};
    expect((await repository.getOverview()).isLeft(), isTrue);
    expect(await storage.read(), isNull);
  });
  test('missing token blocks profile request locally', () async {
    await auth.signOut();
    expect((await repository.getOverview()).isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
  });
  test(
    'old session response cannot populate a newly signed-in account',
    () async {
      adapter.wait = Completer<void>();
      final result = repository.getOverview();
      while (adapter.requests.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      await auth.signIn(const SessionTokens(accessToken: 'new-session'));
      adapter.wait!.complete();
      final failure =
          (await result).fold((value) => value, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.errorCode, ServerErrorCode.cancelled);
    },
  );
  test(
    'malformed profile and unsupported country fail without defaulting to UAE',
    () async {
      adapter.profile['id'] = null;
      expect((await repository.getOverview()).isLeft(), isTrue);
      adapter.profile['id'] = 101;
      adapter.profile['areaCode'] = '999';
      expect((await repository.getPersonalDetails()).isLeft(), isTrue);
    },
  );
  for (final field in ['profileImage', 'image']) {
    test('photo URL from $field resolves against API origin', () async {
      adapter.profile[field] = '/storage/avatar.png';
      final profile = (await repository.getOverview()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(profile.avatar!.path, '/api/open-file');
      expect(profile.avatar!.queryParameters['file'], '/storage/avatar.png');
    });
  }
  test(
    'invalid primary photo falls back to image; unsafe schemes give initials',
    () async {
      adapter.profile['profileImage'] = 'data:image/png;base64,ignored';
      adapter.profile['image'] = 'https://cdn.test/avatar.png';
      var profile = (await repository.getOverview()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(profile.avatar.toString(), 'https://cdn.test/avatar.png');
      adapter.profile['image'] = 'file:///private/avatar.png';
      profile = (await repository.getOverview()).fold(
        (failure) => fail('$failure'),
        (value) => value,
      );
      expect(profile.avatar, isNull);
    },
  );
  test(
    'create PIN sends four-digit text only when profile reports no PIN',
    () async {
      final result = await repository.saveSafetyBoxPin(SafetyBoxPin('0123'));
      expect(
        result.fold((failure) => fail('$failure'), (value) => value),
        SafetyBoxPinStatus.configured,
      );
      expect(adapter.requests.map((o) => o.path), [
        'profile',
        'create-pin',
        'profile',
      ]);
      expect(adapter.requests[1].data, {'pin': '0123'});
      adapter.requests.clear();
      expect(
        (await repository.saveSafetyBoxPin(SafetyBoxPin('4321'))).isLeft(),
        isTrue,
      );
      expect(adapter.requests.length, 1);
    },
  );
}
