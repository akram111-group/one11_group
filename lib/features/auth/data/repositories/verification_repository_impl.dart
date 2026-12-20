import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/models/session_tokens.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/verification_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../models/auth_response_mapper.dart';
import '../models/sign_in_request_model.dart';

@LazySingleton(as: VerificationRepository)
class VerificationRepositoryImpl extends BaseRepositoryImpl
    implements VerificationRepository {
  VerificationRepositoryImpl(this.remote);
  final AuthRemoteDataSource remote;

  Map<String, dynamic> _fields(
    SignInVerificationRequired challenge, {
    String? code,
  }) {
    if (!challenge.isValid) {
      throw const FormatException(
        'A valid verification destination is required',
      );
    }
    return VerificationRequestModel(
      username: challenge.username,
      areaCode: challenge.areaCode,
      otp: code,
    ).toJson()..removeWhere((key, value) => value == null);
  }

  @override
  Future<Either<Failure, SessionTokens>> verify(
    SignInVerificationRequired challenge,
    String code,
  ) => request(() async {
    final otp = code.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      throw const FormatException('A six-digit code is required');
    }
    final body = await AuthResponseMapper.success(
      remote.verifyOtp(_fields(challenge, code: otp)),
    );
    return AuthResponseMapper.tokens(body);
  });

  @override
  Future<Either<Failure, Unit>> resend(SignInVerificationRequired challenge) =>
      request(() async {
        final body = await AuthResponseMapper.success(
          remote.resendOtp(_fields(challenge)),
        );
        if (body.data != null) {
          throw const FormatException('Unexpected resend response');
        }
        return unit;
      });
}
