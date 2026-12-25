import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../domain/repositories/account_deletion_repository.dart';
import '../datasources/profile_remote_datasource.dart';

@LazySingleton(as: AccountDeletionRepository)
class AccountDeletionRepositoryImpl extends BaseRepositoryImpl
    implements AccountDeletionRepository {
  AccountDeletionRepositoryImpl(this.remote, this.auth);
  final ProfileRemoteDataSource remote;
  final AuthCubit auth;

  @override
  Future<Either<Failure, Unit>> deleteOwnAccount() async {
    if (auth.state != AuthStatus.authenticated) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    final revision = auth.revision;
    final result = await request(() async {
      try {
        final profile = await remote.getProfile();
        final data = profile.data.data;
        if (profile.response.statusCode != 200 ||
            profile.data.error != null ||
            profile.data.errorsMessage != null ||
            data is! Map ||
            data['id'] is! int ||
            (data['id'] as int) <= 0) {
          throw const FormatException('Own profile identity is unavailable');
        }
        if (auth.revision != revision ||
            auth.state != AuthStatus.authenticated) {
          throw const FormatException('Session changed');
        }
        // Only the server's current-profile ID is eligible; never accept a
        // navigation argument, text field or cached managed-user identifier.
        final response = await remote.deleteOwnAccount(data['id'] as int, {
          AuthInterceptor.expectedRevision: revision,
        });
        if (response.response.statusCode != 200 ||
            response.data.data != null ||
            response.data.message?.trim().isNotEmpty != true ||
            response.data.error != null ||
            response.data.errorsMessage != null) {
          throw const FormatException('Deletion was not confirmed');
        }
        return unit;
      } on TypeError {
        throw const FormatException('Invalid deletion response');
      }
    });
    if (auth.revision != revision) {
      final expired = result.fold(
        (f) => f is ServerFailure && f.statusCode == 401,
        (_) => false,
      );
      if (expired && auth.state == AuthStatus.unauthenticated) return result;
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result.leftMap(
      (f) => f is ServerFailure && (f.statusCode ?? 0) >= 500
          ? ServerFailure(errorCode: f.errorCode, statusCode: f.statusCode)
          : f,
    );
  }
}
