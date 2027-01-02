import 'package:dartz/dartz.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/features/safety_box/domain/repositories/safety_box_repository.dart';
import 'package:one11_group/injection.dart';

/// Integration-only fixture. Never touches the device keychain or a live API.
class SafetyBoxFixture implements SafetyBoxRepository {
  SafetyBoxPinStatus status = SafetyBoxPinStatus.notSet;
  Failure? failure;
  int requests = 0;

  static Future<SafetyBoxFixture> install() async {
    await getIt.unregister<AuthBloc>();
    getIt.registerSingleton<AuthBloc>(
      AuthBloc(storage: _MemoryTokenStorage()),
      dispose: (bloc) => bloc.close(),
    );
    await getIt.unregister<SafetyBoxRepository>();
    final fixture = SafetyBoxFixture();
    getIt.registerSingleton<SafetyBoxRepository>(fixture);
    return fixture;
  }

  Future<void> signIn() => getIt<AuthBloc>().signIn(
    const SessionTokens(accessToken: 'integration-test-only'),
  );

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus() async {
    requests++;
    final error = failure;
    return error == null ? Right(status) : Left(error);
  }
}

class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage() : super(const FlutterSecureStorage());
  SessionTokens? _tokens;
  @override
  Future<SessionTokens?> read() async => _tokens;
  @override
  Future<void> save(SessionTokens tokens) async => _tokens = tokens;
  @override
  Future<void> clear() async => _tokens = null;
}
