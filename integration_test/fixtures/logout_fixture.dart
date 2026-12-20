import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/auth/domain/repositories/logout_repository.dart';
import 'package:one11_group/injection.dart';

class LogoutFixture implements LogoutRepository {
  int calls = 0;
  Failure? failure;
  Future<Either<Failure, Unit>>? pending;

  @override
  Future<Either<Failure, Unit>> logout() async {
    ++calls;
    if (pending != null) return pending!;
    return failure == null ? const Right(unit) : Left(failure!);
  }

  static Future<LogoutFixture> install() async {
    await getIt.unregister<LogoutRepository>();
    final fixture = LogoutFixture();
    getIt.registerSingleton<LogoutRepository>(fixture);
    return fixture;
  }
}
