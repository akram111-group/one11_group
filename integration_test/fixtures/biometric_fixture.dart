import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/auth/data/services/biometric_login_service.dart';
import 'package:one11_group/injection.dart';
import 'account_fixture.dart';

/// Explicit local-auth test double: never invokes a device prompt.
class BiometricFixtureAuthenticator extends LocalAuthentication {
  List<BiometricType> types = [BiometricType.face];
  bool result = true;
  Object? error;
  int prompts = 0;
  bool? biometricOnlyRequested;
  Future<void>? pending;
  Completer<void>? promptStarted;
  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => types;
  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    prompts++;
    if (promptStarted?.isCompleted == false) promptStarted!.complete();
    biometricOnlyRequested = biometricOnly;
    if (pending != null) await pending;
    if (error != null) throw error!;
    return result;
  }
}

/// Session JSON persists only in this fixture map, never the simulator keychain.
class BiometricFixtureSecureStorage extends FlutterSecureStorage {
  final values = <String, String>{};
  bool failWrite = false;
  @override
  Future<String?> read({
    required String key,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic wOptions,
    dynamic mOptions,
    dynamic webOptions,
  }) async => values[key];
  @override
  Future<void> write({
    required String key,
    required String? value,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic wOptions,
    dynamic mOptions,
    dynamic webOptions,
  }) async {
    if (failWrite) throw Exception('Fixture storage write failed');
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic wOptions,
    dynamic mOptions,
    dynamic webOptions,
  }) async {
    values.remove(key);
  }
}

class BiometricFixtureSession {
  BiometricFixtureSession(
    this.storage,
    this.auth,
    this.device,
    this.account,
    this.service,
  );
  final TokenStorage storage;
  final AuthBloc auth;
  final BiometricFixtureAuthenticator device;
  final AccountDesignFixture account;
  final BiometricLoginService service;
  static Future<BiometricFixtureSession> install({bool locked = false}) async {
    await getIt.unregister<BiometricLoginService>();
    await getIt.unregister<AuthBloc>();
    await getIt.unregister<TokenStorage>();
    await getIt.unregister<LocalAuthentication>();
    final storage = TokenStorage(BiometricFixtureSecureStorage());
    final auth = AuthBloc(storage: storage);
    final device = BiometricFixtureAuthenticator();
    final account = await AccountDesignFixture.install();
    final service = BiometricLoginService(storage, device, auth, account);
    getIt.registerSingleton<TokenStorage>(storage);
    getIt.registerSingleton<AuthBloc>(auth, dispose: (value) => value.close());
    getIt.registerSingleton<LocalAuthentication>(device);
    getIt.registerSingleton<BiometricLoginService>(service);
    await auth.signIn(
      const SessionTokens(accessToken: 'native-biometric-fixture'),
    );
    if (locked) {
      final result = await service.enable('Fixture setup');
      if (result != BiometricLoginResult.success) {
        throw StateError('Fixture setup failed');
      }
      await auth.lockSavedSession();
    }
    return BiometricFixtureSession(storage, auth, device, account, service);
  }
}
