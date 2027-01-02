import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/sign_in_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../models/sign_in_request_model.dart';
import '../models/auth_response_mapper.dart';

@LazySingleton(as: SignInRepository)
class SignInRepositoryImpl extends BaseRepositoryImpl
    implements SignInRepository {
  SignInRepositoryImpl(this.remote);
  final AuthRemoteDataSource remote;

  @override
  Future<Either<Failure, SignInResult>> signIn(SignInCredentials credentials) =>
      request(() async {
        final (challenge, password) = switch (credentials) {
          EmailSignInCredentials(:final email, :final password) => (
            SignInVerificationRequired(username: email.trim()),
            password,
          ),
          PhoneSignInCredentials(
            :final callingCode,
            :final nationalNumber,
            :final password,
          ) =>
            (
              SignInVerificationRequired(
                username: nationalNumber.trim(),
                areaCode: callingCode.trim().replaceFirst(RegExp(r'^\+'), ''),
              ),
              password,
            ),
        };
        if (!challenge.isValid || password.isEmpty) {
          throw const FormatException(
            'A valid identifier and password are required',
          );
        }
        final model = SignInRequestModel(
          username: challenge.username,
          password: password,
          areaCode: challenge.areaCode,
        );
        final fields = model.toJson()
          ..removeWhere((key, value) => value == null);
        final body = await AuthResponseMapper.success(remote.login(fields));
        if (body.data == null) return challenge;
        return SignInAuthenticated(AuthResponseMapper.tokens(body));
      });

  @override
  Future<Either<Failure, SignInResult>> signInWithUaePass() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
