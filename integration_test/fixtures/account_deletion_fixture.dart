import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/account/domain/repositories/account_deletion_repository.dart';
import 'package:one11_group/injection.dart';

/// No live delete requests or mutations; explicit UI acceptance only.
class AccountDeletionFixture implements AccountDeletionRepository {
  int calls = 0;
  Failure? failure;
  @override
  Future<Either<Failure, Unit>> deleteOwnAccount() async {
    calls++;
    return failure == null ? const Right(unit) : Left(failure!);
  }

  static Future<AccountDeletionFixture> install() async {
    await getIt.unregister<AccountDeletionRepository>();
    final fixture = AccountDeletionFixture();
    getIt.registerSingleton<AccountDeletionRepository>(fixture);
    return fixture;
  }
}
