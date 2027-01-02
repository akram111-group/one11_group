import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/data/datasources/profile_remote_datasource.dart';
import 'package:one11_group/features/account/data/repositories/account_repository_impl.dart';
import 'package:one11_group/features/account/data/repositories/account_security_repository_impl.dart';
import 'package:one11_group/features/account/domain/entities/password_change.dart';
import 'package:one11_group/features/account/domain/entities/pin_reset_token.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/safety_box/data/datasources/save_box_remote_datasource.dart';
import 'package:one11_group/features/safety_box/data/repositories/save_box_repository_impl.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/features/visa/data/repositories/visa_nationality_repository_impl.dart';
import 'package:one11_group/features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'package:one11_group/features/auth/data/repositories/logout_repository_impl.dart';
import 'package:one11_group/features/auth/data/repositories/password_recovery_repository_impl.dart';
import 'package:one11_group/features/auth/data/repositories/registration_repository_impl.dart';
import 'package:one11_group/features/auth/data/repositories/sign_in_repository_impl.dart';
import 'package:one11_group/features/auth/data/repositories/verification_repository_impl.dart';
import 'package:one11_group/features/auth/domain/entities/registration_details.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_credentials.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/presentation/blocs/logout/logout_bloc.dart';
import 'package:one11_group/features/auth/presentation/blocs/sign_in/sign_in_bloc.dart';
import 'package:one11_group/features/auth/presentation/blocs/verification/verification_bloc.dart';
import 'package:one11_group/injectable_module.dart';

class _Config implements Configuration {
  _Config(this.baseUrl);
  @override
  final String baseUrl;
}

class _Module extends InjectableModule {}

class _LocalHttpOverrides extends HttpOverrides {}

final class _UploadFile extends PlatformFile {
  final Uint8List bytes = Uint8List.fromList(utf8.encode('%PDF-1.4\nfixture'));
  @override
  String get name => 'fixture.pdf';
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

/// Real local HTTP, production Dio factory and generated Retrofit clients.
/// The latest Postman First Login is POST login followed by saving data.token;
/// its CSRF helper is only for web-session routes, not native Bearer requests.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HttpServer server;
  late Dio dio;
  late _Config config;
  late AppSettings settings;
  late TokenStorage storage;
  late AuthBloc auth;
  late AuthRemoteDataSource remote;
  final requests =
      <
        ({String method, String path, Map<String, String> headers, String body})
      >[];
  var verifiedLogin = false;
  var rejectProfile = false;
  var redirectProfile = false;
  String? currentPin;
  final resetLinkToken = List.filled(60, 'R').join();
  final files = <Map<String, Object>>[];
  const fixtureToken = '1|postman-transport-fixture';
  final profile = {
    'id': 101,
    'name': 'Sample',
    'lastName': 'Client',
    'email': 'client@example.com',
    'areaCode': '971',
    'mobile': '0501234567',
    'dob': '1990-01-31',
    'pin': null,
  };

  Dio localTransport(Dio client) => client
    ..httpClientAdapter = IOHttpClientAdapter(
      // Flutter's widget-test binding otherwise replaces HTTP with a 400 stub.
      createHttpClient: () => HttpOverrides.runWithHttpOverrides(
        () => HttpClient(),
        _LocalHttpOverrides(),
      ),
    );

  setUp(() async {
    requests.clear();
    verifiedLogin = false;
    rejectProfile = false;
    redirectProfile = false;
    currentPin = null;
    profile['pin'] = null;
    profile.remove('profileImage');
    profile.remove('visa_nationality');
    files.clear();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    settings = AppSettings(await SharedPreferences.getInstance());
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    config = _Config('http://127.0.0.1:${server.port}/api/');
    dio = localTransport(_Module().dio(config, settings, storage, auth));
    remote = AuthRemoteDataSourceImpl(dio, config);
    server.listen((request) async {
      final bytes = await request.expand((chunk) => chunk).toList();
      final body =
          request.headers.contentType?.mimeType == 'multipart/form-data'
          ? latin1.decode(bytes)
          : utf8.decode(bytes);
      final headers = <String, String>{};
      request.headers.forEach((key, value) => headers[key] = value.join(','));
      requests.add((
        method: request.method,
        path: request.uri.path,
        headers: headers,
        body: body,
      ));
      final response = request.response;
      response.headers.contentType = ContentType.json;
      // Verify that native HTTP does not retain a web session even when the API
      // issues cookies. Protected calls must still use the saved Bearer token.
      response.cookies.add(
        Cookie('laravel_session', 'fixture-web-session')..path = '/',
      );
      response.cookies.add(Cookie('XSRF-TOKEN', 'fixture-xsrf')..path = '/');
      if (redirectProfile && request.uri.path == '/api/profile') {
        response.statusCode = 302;
        response.headers.set(HttpHeaders.locationHeader, '/outside-api');
        await response.close();
        return;
      }
      const publicPaths = {
        '/api/register',
        '/api/login',
        '/api/verify-otp',
        '/api/resend-otp',
        '/api/forgot-password',
        '/api/reset-password',
      };
      if (!publicPaths.contains(request.uri.path) &&
          request.headers.value('authorization') != 'Bearer $fixtureToken') {
        response.statusCode = 401;
        response.write(jsonEncode({'message': 'Unauthenticated.'}));
        await response.close();
        return;
      }
      Object payload = {'message': 'Success', 'data': null};
      switch ((request.method, request.uri.path)) {
        case ('POST', '/api/register'):
          payload = {
            'message': 'Account has been created successfuly!',
            'data': null,
          };
        case ('POST', '/api/login'):
          payload = {
            'message': verifiedLogin
                ? 'Login successful.'
                : 'OTP has been sent to your email',
            'data': verifiedLogin ? {'token': fixtureToken} : null,
          };
        case ('PUT', '/api/verify-otp'):
          if ((jsonDecode(body) as Map)['otp'] != '012345') {
            response.statusCode = 400;
            payload = {'message': 'OTP does not match!', 'data': null};
          } else {
            payload = {
              'message': 'OTP verified successfully.',
              'data': {'token': fixtureToken},
            };
          }
        case ('PUT', '/api/resend-otp'):
        case ('PUT', '/api/forgot-password'):
        case ('PUT', '/api/reset-password'):
          break;
        case ('PUT', '/api/change-password'):
          break;
        case ('POST', '/api/create-pin'):
          currentPin = (jsonDecode(body) as Map)['pin'] as String;
          profile['pin'] = 'fixture-presence-only';
        case ('POST', '/api/change-pin'):
          final input = jsonDecode(body) as Map;
          if (input['old_pin'] != currentPin) {
            response.statusCode = 400;
            payload = {'message': 'Current PIN does not match.', 'data': null};
          } else {
            currentPin = input['new_pin'] as String;
          }
        case ('GET', '/api/pin-reset'):
          break;
        case ('GET', '/api/verify-pin-reset'):
          if (request.uri.queryParameters['token'] != resetLinkToken) {
            response.statusCode = 400;
            payload = {'error': 'Invalid verification token.'};
          } else {
            currentPin = null;
            profile['pin'] = null;
          }
        case ('POST', '/api/profile/nationality'):
          profile['visa_nationality'] =
              (jsonDecode(body) as Map)['nationality'];
          payload = {
            'message': 'Saved',
            'data': {'visa_nationality': profile['visa_nationality']},
          };
        case ('POST', '/api/user-files'):
          if ((jsonDecode(body) as Map)['pin'] != currentPin ||
              currentPin == null) {
            response.statusCode = 403;
            payload = {'error': 'Invalid PIN'};
          } else {
            payload = files;
          }
        case ('POST', '/api/user-files/upload'):
          files.add({'id': 13, 'file': 'files/fixture.pdf'});
          payload = {'message': 'Uploaded', 'files': files};
        case ('POST', '/api/user-files/delete'):
          final id = (jsonDecode(body) as Map)['id'];
          files.removeWhere((f) => f['id'] == id);
          payload = {'message': 'Deleted', 'files': files};
        case ('GET', '/api/profile'):
        case ('POST', '/api/profile'):
        case ('GET', '/api/logout'):
          if (rejectProfile ||
              request.headers.value('authorization') !=
                  'Bearer $fixtureToken') {
            response.statusCode = 401;
            payload = {'message': 'Unauthenticated.'};
          } else if (request.method == 'GET' &&
              request.uri.path == '/api/profile') {
            payload = {'message': '', 'data': profile};
          } else if (request.method == 'POST' &&
              request.uri.path == '/api/profile' &&
              body.contains('name="profileImage"')) {
            profile['profileImage'] = 'files/avatar.png';
          }
        default:
          response.statusCode = 404;
          payload = {'message': 'Unexpected endpoint'};
      }
      response.write(jsonEncode(payload));
      await response.close();
    });
  });
  tearDown(() async {
    dio.close(force: true);
    await server.close(force: true);
    await auth.close();
  });

  void checkNativeHeaders() {
    for (final request in requests) {
      expect(request.headers['accept'], 'application/json');
      expect(request.headers['cookie'], isNull);
      expect(request.headers['x-xsrf-token'], isNull);
      expect(request.path, isNot(contains('csrf-cookie')));
    }
  }

  test(
    'an API redirect never forwards the Bearer token outside the API path',
    () async {
      await auth.signIn(const SessionTokens(accessToken: fixtureToken));
      redirectProfile = true;
      final result = await AccountRepositoryImpl(
        ProfileRemoteDataSource(dio, config),
        config,
        auth,
        await SharedPreferences.getInstance(),
      ).getOverview();
      expect(result.isLeft(), isTrue);
      expect(
        requests
            .where((r) => r.path == '/outside-api')
            .any((r) => r.headers.containsKey('authorization')),
        isFalse,
        reason:
            'A redirect must not carry API credentials outside the API path',
      );
      expect(requests.map((r) => r.path), ['/api/profile']);
      expect(auth.state, AuthStatus.authenticated);
    },
  );

  test(
    'all 18 Postman client endpoints work together over native HTTP',
    () async {
      final registration = await RegistrationRepositoryImpl(remote).register(
        RegistrationDetails(
          firstName: 'Sample',
          lastName: 'Client',
          dateOfBirth: DateTime(1990, 1, 31),
          callingCode: '+971',
          nationalNumber: '0501234567',
          email: 'client@example.com',
          password: 'Password123',
          passwordConfirmation: 'Password123',
          acceptedTerms: true,
        ),
      );
      expect(registration.isRight(), isTrue);
      expect(await storage.read(), isNull);
      final login = SignInBloc(
        signInRepository: SignInRepositoryImpl(remote),
        session: auth,
      );
      addTearDown(login.close);
      login.add(
        SignInRequested(
          const EmailSignInCredentials(
            email: 'client@example.com',
            password: 'Password123',
          ),
        ),
      );
      await login.stream.firstWhere(
        (s) => s is SignInSuccessful || s is SignInFailure,
      );
      final challenge = login.state.data! as SignInVerificationRequired;
      final verification = VerificationBloc(
        verificationRepository: VerificationRepositoryImpl(remote),
        session: auth,
        challenge: challenge,
      );
      addTearDown(verification.close);
      verification.add(VerificationResendRequested());
      await verification.stream.firstWhere(
        (s) => s is VerificationSuccessful || s is VerificationFailure,
      );
      verification.add(VerificationSubmitted('012345'));
      await verification.stream.firstWhere(
        (s) => s is VerificationSuccessful || s is VerificationFailure,
      );
      expect((await storage.read())!.accessToken, fixtureToken);

      final profileRemote = ProfileRemoteDataSource(dio, config);
      final account = AccountRepositoryImpl(
        profileRemote,
        config,
        auth,
        await SharedPreferences.getInstance(),
      );
      final details = (await account.getPersonalDetails()).getOrElse(
        () => fail('Profile failed'),
      );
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
      final updated = (await account.savePersonalDetails(
        details,
        photo: photo,
      )).getOrElse(() => fail('Profile upload failed'));
      expect(updated.avatar!.path, '/api/open-file');
      expect(updated.avatar!.queryParameters['file'], 'files/avatar.png');
      final upload = requests.singleWhere(
        (r) => r.method == 'POST' && r.path == '/api/profile',
      );
      expect(
        upload.body,
        contains('name="profileImage"; filename="avatar.png"'),
      );

      final nationality = VisaNationalityRepositoryImpl(profileRemote, auth);
      expect(
        (await nationality.load()).getOrElse(
          () => fail('Nationality load failed'),
        ),
        isNull,
      );
      expect(
        (await nationality.save(
          'ae',
        )).getOrElse(() => fail('Nationality save failed')),
        'AE',
      );
      expect(
        (await nationality.load()).getOrElse(
          () => fail('Nationality reload failed'),
        ),
        'AE',
      );

      final recovery = PasswordRecoveryRepositoryImpl(
        localTransport(Dio(BaseOptions(baseUrl: config.baseUrl))),
      );
      addTearDown(recovery.dispose);
      expect(
        (await recovery.requestCode(
          const SignInVerificationRequired(username: 'client@example.com'),
        )).isRight(),
        isTrue,
      );
      expect((await recovery.verify('012345')).isRight(), isTrue);
      expect(
        (await recovery.changePassword(
          'NewPassword123',
          'NewPassword123',
        )).isRight(),
        isTrue,
      );
      expect((await storage.read())!.accessToken, fixtureToken);

      final security = AccountSecurityRepositoryImpl(profileRemote, auth);
      expect(
        (await security.changePassword(
          PasswordChange(
            current: 'NewPassword123',
            password: 'NextPassword123',
            confirmation: 'NextPassword123',
          ),
        )).isRight(),
        isTrue,
      );
      expect(
        (await account.saveSafetyBoxPin(
          SafetyBoxPin('0123'),
        )).getOrElse(() => fail('PIN creation failed')),
        SafetyBoxPinStatus.configured,
      );
      expect(
        (await security.changePin(
          SafetyBoxPin('0123'),
          SafetyBoxPin('0042'),
        )).isRight(),
        isTrue,
      );

      final box = SaveBoxRepositoryImpl(
        SaveBoxRemoteDataSource(dio, config),
        auth,
        dio,
      );
      addTearDown(box.lock);
      final before = requests.length;
      expect((await box.upload(_UploadFile())).isLeft(), isTrue);
      expect((await box.delete(12)).isLeft(), isTrue);
      expect(requests.length, before);
      expect((await box.open(SafetyBoxPin('9999'))).isLeft(), isTrue);
      expect(auth.state, AuthStatus.authenticated);
      files.add({'id': 12, 'file': 'files/original.pdf'});
      expect(
        (await box.open(
          SafetyBoxPin('0042'),
        )).getOrElse(() => fail('Save Box failed')).single.id,
        12,
      );
      expect(
        (await box.upload(
          _UploadFile(),
        )).getOrElse(() => fail('File upload failed')).length,
        2,
      );
      expect(
        requests.last.body,
        contains('name="file"; filename="fixture.pdf"'),
      );
      expect(
        (await box.delete(
          12,
        )).getOrElse(() => fail('File delete failed')).single.id,
        13,
      );
      expect((await box.requestPinReset()).isRight(), isTrue);
      box.lock();
      expect(
        (await security.confirmPinReset(
          PinResetToken(resetLinkToken),
        )).getOrElse(() => fail('PIN reset failed')),
        SafetyBoxPinStatus.notSet,
      );
      expect(
        (await account.saveSafetyBoxPin(SafetyBoxPin('0077'))).isRight(),
        isTrue,
      );

      final logout = LogoutBloc(
        logoutRepository: LogoutRepositoryImpl(remote),
        auth: auth,
      );
      addTearDown(logout.close);
      logout.add(LogoutRequested());
      await logout.stream.firstWhere(
        (s) => s is LogoutSuccessful || s is LogoutFailure,
      );
      expect(logout.state, isA<LogoutSuccessful>());
      expect(await storage.read(), isNull);
      final snapshot =
          jsonDecode(
                File(
                  'test/fixtures/auth_profile_postman_endpoints.json',
                ).readAsStringSync(),
              )
              as Map;
      final expected = (snapshot['endpoints'] as List)
          .map((x) => '${x['method']} ${x['path']}')
          .toSet();
      expect(expected.length, 18);
      expect(requests.map((r) => '${r.method} ${r.path}').toSet(), expected);
      const publicPaths = {
        '/api/register',
        '/api/login',
        '/api/verify-otp',
        '/api/resend-otp',
        '/api/forgot-password',
        '/api/reset-password',
      };
      for (final r in requests) {
        expect(
          r.headers['authorization'],
          publicPaths.contains(r.path) ? isNull : 'Bearer $fixtureToken',
        );
      }
      checkNativeHeaders();
    },
  );

  for (final mobile in [false, true]) {
    test(
      'Postman signup → ${mobile ? 'mobile' : 'email'} OTP → profile → logout without CSRF',
      () async {
        final created = await RegistrationRepositoryImpl(remote).register(
          RegistrationDetails(
            firstName: 'Sample',
            lastName: 'Client',
            dateOfBirth: DateTime(1990, 1, 31),
            callingCode: '+971',
            nationalNumber: '0501234567',
            email: 'client@example.com',
            password: 'Password123',
            passwordConfirmation: 'Password123',
            acceptedTerms: true,
          ),
        );
        expect(
          created.getOrElse(() => fail('Registration failed')),
          isA<RegistrationCreated>(),
        );
        expect(await storage.read(), isNull);
        expect(requests.map((r) => r.path), ['/api/register']);
        expect(
          requests.single.headers['content-type'],
          startsWith('multipart/form-data;'),
        );

        final signIn = SignInBloc(
          signInRepository: SignInRepositoryImpl(remote),
          session: auth,
        );
        addTearDown(signIn.close);
        signIn.add(
          SignInRequested(
            mobile
                ? const PhoneSignInCredentials(
                    callingCode: '+971',
                    nationalNumber: '0501234567',
                    password: 'Password123',
                  )
                : const EmailSignInCredentials(
                    email: 'client@example.com',
                    password: 'Password123',
                  ),
          ),
        );
        await signIn.stream.firstWhere(
          (s) => s is SignInSuccessful || s is SignInFailure,
        );
        expect(signIn.state, isA<SignInSuccessful>());
        final challenge = signIn.state.data! as SignInVerificationRequired;
        final identifier = {
          'username': mobile ? '0501234567' : 'client@example.com',
          if (mobile) 'areaCode': '971',
        };
        expect(jsonDecode(requests.last.body), {
          ...identifier,
          'password': 'Password123',
        });
        expect(await storage.read(), isNull);
        final verification = VerificationBloc(
          verificationRepository: VerificationRepositoryImpl(remote),
          session: auth,
          challenge: challenge,
        );
        addTearDown(verification.close);
        verification.add(VerificationSubmitted('654321'));
        await verification.stream.firstWhere(
          (s) => s is VerificationSuccessful || s is VerificationFailure,
        );
        expect(verification.state, isA<VerificationFailure>());
        expect(await storage.read(), isNull);
        verification.add(VerificationResendRequested());
        await verification.stream.firstWhere(
          (s) => s is VerificationSuccessful || s is VerificationFailure,
        );
        expect(jsonDecode(requests.last.body), identifier);
        verification.add(VerificationSubmitted('012345'));
        await verification.stream.firstWhere(
          (s) => s is VerificationSuccessful || s is VerificationFailure,
        );
        expect(jsonDecode(requests.last.body), {
          ...identifier,
          'otp': '012345',
        });
        expect(verification.state, isA<VerificationSuccessful>());
        expect((await storage.read())!.accessToken, fixtureToken);
        expect((await storage.read())!.refreshToken, isNull);
        expect((await storage.read())!.accessExpiresAt, isNull);
        final restored = AuthBloc(storage: storage);
        addTearDown(restored.close);
        await restored.restore();
        expect(restored.state, AuthStatus.authenticated);

        final account = AccountRepositoryImpl(
          ProfileRemoteDataSource(dio, config),
          config,
          auth,
          await SharedPreferences.getInstance(),
        );
        final details = (await account.getPersonalDetails()).getOrElse(
          () => fail('Profile failed'),
        );
        expect(details.email, 'client@example.com');
        expect((await account.savePersonalDetails(details)).isRight(), isTrue);
        final logout = LogoutBloc(
          logoutRepository: LogoutRepositoryImpl(remote),
          auth: auth,
        );
        addTearDown(logout.close);
        logout.add(LogoutRequested());
        await logout.stream.firstWhere(
          (s) => s is LogoutSuccessful || s is LogoutFailure,
        );
        expect(logout.state, isA<LogoutSuccessful>());
        expect(await storage.read(), isNull);
        expect(auth.state, AuthStatus.unauthenticated);
        expect(requests.map((r) => '${r.method} ${r.path}'), [
          'POST /api/register',
          'POST /api/login',
          'PUT /api/verify-otp',
          'PUT /api/resend-otp',
          'PUT /api/verify-otp',
          'GET /api/profile',
          'POST /api/profile',
          'GET /api/profile',
          'GET /api/logout',
        ]);
        for (final request in requests) {
          expect(
            request.headers['authorization'],
            ['/api/profile', '/api/logout'].contains(request.path)
                ? 'Bearer $fixtureToken'
                : isNull,
          );
        }
        checkNativeHeaders();
      },
    );
  }

  test(
    'First Login saves data.token; profile 401 clears the matching saved token',
    () async {
      verifiedLogin = true;
      final signIn = SignInBloc(
        signInRepository: SignInRepositoryImpl(remote),
        session: auth,
      );
      addTearDown(signIn.close);
      signIn.add(
        SignInRequested(
          const EmailSignInCredentials(
            email: 'client@example.com',
            password: 'Password123',
          ),
        ),
      );
      await signIn.stream.firstWhere(
        (s) => s is SignInSuccessful || s is SignInFailure,
      );
      expect(signIn.state, isA<SignInSuccessful>());
      expect((await storage.read())!.accessToken, fixtureToken);
      rejectProfile = true;
      final result = await AccountRepositoryImpl(
        ProfileRemoteDataSource(dio, config),
        config,
        auth,
        await SharedPreferences.getInstance(),
      ).getOverview();
      expect(result.isLeft(), isTrue);
      expect(await storage.read(), isNull);
      expect(auth.state, AuthStatus.unauthenticated);
      checkNativeHeaders();
    },
  );

  for (final mobile in [false, true]) {
    test(
      'Postman ${mobile ? 'mobile' : 'email'} recovery stays isolated from the saved login',
      () async {
        await auth.signIn(
          const SessionTokens(accessToken: 'existing-fixture-session'),
        );
        final recovery = PasswordRecoveryRepositoryImpl(
          localTransport(Dio(BaseOptions(baseUrl: config.baseUrl))),
        );
        addTearDown(recovery.dispose);
        final destination = SignInVerificationRequired(
          username: mobile ? '0501234567' : 'client@example.com',
          areaCode: mobile ? '971' : null,
        );
        expect((await recovery.requestCode(destination)).isRight(), isTrue);
        expect((await recovery.verify('654321')).isLeft(), isTrue);
        expect(
          (await recovery.changePassword(
            'Password123',
            'Password123',
          )).isLeft(),
          isTrue,
        );
        expect(requests.any((r) => r.path == '/api/reset-password'), isFalse);
        expect((await recovery.resend()).isRight(), isTrue);
        expect((await recovery.verify('012345')).isRight(), isTrue);
        expect(jsonDecode(requests.last.body), {
          'username': destination.username,
          if (mobile) 'areaCode': '971',
          'otp': '012345',
          'type': 'resetPassword',
        });
        expect(
          (await recovery.changePassword(
            'Password123',
            'Password123',
          )).isRight(),
          isTrue,
        );
        expect(jsonDecode(requests.last.body), {
          'username': destination.username,
          if (mobile) 'areaCode': '971',
          'password': 'Password123',
          'password_confirmation': 'Password123',
        });
        expect((await storage.read())!.accessToken, 'existing-fixture-session');
        for (final request in requests) {
          expect(request.headers['authorization'], isNull);
        }
        checkNativeHeaders();
      },
    );
  }
}
