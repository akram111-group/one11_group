import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../account/data/datasources/profile_remote_datasource.dart';
import '../../domain/repositories/visa_nationality_repository.dart';

@LazySingleton(as: VisaNationalityRepository)
class VisaNationalityRepositoryImpl extends BaseRepositoryImpl
    implements VisaNationalityRepository {
  VisaNationalityRepositoryImpl(this.remote, this.auth);
  final ProfileRemoteDataSource remote;
  final AuthCubit auth;
  static String _code(Object? value) {
    if (value is! String || !RegExp(r'^[a-zA-Z]{2}$').hasMatch(value.trim())) {
      throw const FormatException('Two-letter country code required');
    }
    return value.trim().toUpperCase();
  }

  Future<Either<Failure, T>> _scoped<T>(Future<T> Function() body) async {
    final revision = auth.revision;
    final result = await request(() async {
      try {
        return await body();
      } on TypeError {
        throw const FormatException('Invalid nationality response');
      }
    });
    return revision == auth.revision
        ? result
        : const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
  }

  @override
  Future<Either<Failure, String?>> load() => _scoped(() async {
    final response = await remote.getProfile();
    final body = response.data;
    if (response.response.statusCode != 200 ||
        body.data is! Map ||
        body.error != null ||
        body.errorsMessage != null) {
      throw const FormatException('Invalid profile response');
    }
    final value = (body.data as Map)['visa_nationality'];
    return value == null || value == '' ? null : _code(value);
  });
  @override
  Future<Either<Failure, String>> save(String countryCode) => _scoped(() async {
    final response = await remote.saveVisaNationality({
      'nationality': _code(countryCode),
    });
    final body = response.data;
    if (response.response.statusCode != 200 ||
        body.data is! Map ||
        body.message?.trim().isNotEmpty != true ||
        body.error != null ||
        body.errorsMessage != null) {
      throw const FormatException('Invalid nationality response');
    }
    return _code((body.data as Map)['visa_nationality']);
  });
}
