import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/logout_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../models/auth_response_mapper.dart';

@LazySingleton(as: LogoutRepository)
class LogoutRepositoryImpl extends BaseRepositoryImpl
    implements LogoutRepository {
  LogoutRepositoryImpl(this.remote);
  final AuthRemoteDataSource remote;

  @override
  Future<Either<Failure, Unit>> logout() => request(() async {
    final response = await AuthResponseMapper.success(remote.logout());
    if (response.data != null) {
      throw const FormatException('Unexpected logout response');
    }
    return unit;
  });
}
