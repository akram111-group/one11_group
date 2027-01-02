import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../domain/entities/password_change.dart';
import '../../domain/entities/pin_reset_token.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../../domain/repositories/account_security_repository.dart';
import '../datasources/profile_remote_datasource.dart';

@LazySingleton(as: AccountSecurityRepository)
class AccountSecurityRepositoryImpl extends BaseRepositoryImpl
    implements AccountSecurityRepository {
  AccountSecurityRepositoryImpl(this.remote, this.auth);
  final ProfileRemoteDataSource remote;
  final AuthBloc auth;

  Future<Either<Failure, T>> _scoped<T>(
    Future<T> Function(int revision) body,
  ) async {
    if (auth.state != AuthStatus.authenticated) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    final revision = auth.revision;
    final result = await request(() async {
      try {
        return await body(revision);
      } on TypeError {
        throw const FormatException('Invalid security response');
      }
    });
    if (revision != auth.revision) {
      final expired = result.fold(
        (failure) => failure is ServerFailure && failure.statusCode == 401,
        (_) => false,
      );
      if (expired && auth.state == AuthStatus.unauthenticated) {
        return result;
      }
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result.leftMap(
      (failure) => failure is ServerFailure && (failure.statusCode ?? 0) >= 500
          ? ServerFailure(
              errorCode: failure.errorCode,
              statusCode: failure.statusCode,
            )
          : failure,
    );
  }

  void _success(HttpResponse<BaseResponse<dynamic>> response) {
    final body = response.data;
    if (response.response.statusCode != 200 ||
        body.message?.trim().isNotEmpty != true ||
        body.data != null ||
        body.error != null ||
        body.errorsMessage != null) {
      throw const FormatException('Invalid security response');
    }
  }

  Future<SafetyBoxPinStatus> _confirmStatus(
    int revision,
    SafetyBoxPinStatus expected,
  ) async {
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    final response = await remote.getProfile();
    final data = response.data.data;
    if (response.response.statusCode != 200 ||
        data is! Map ||
        !data.containsKey('pin') ||
        response.data.error != null ||
        response.data.errorsMessage != null) {
      throw const FormatException('Invalid profile response');
    }
    final status = data['pin'] == null
        ? SafetyBoxPinStatus.notSet
        : SafetyBoxPinStatus.configured;
    if (status != expected) {
      throw const FormatException('PIN status not confirmed');
    }
    return status;
  }

  @override
  Future<Either<Failure, Unit>> changePassword(
    PasswordChange input,
  ) => _scoped((_) async {
    // Own-account flow only: never send user_id or depend on a web OTP session.
    _success(
      await remote.changePassword({
        'old_password': input.current,
        'password': input.password,
        'password_confirmation': input.confirmation,
      }),
    );
    return unit;
  });

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> changePin(
    SafetyBoxPin current,
    SafetyBoxPin replacement,
  ) => _scoped((revision) async {
    _success(
      await remote.changePin({
        'old_pin': current.value,
        'new_pin': replacement.value,
      }),
    );
    return _confirmStatus(revision, SafetyBoxPinStatus.configured);
  });

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> confirmPinReset(
    PinResetToken token,
  ) => _scoped((revision) async {
    _success(
      await remote.confirmPinReset(token.value, {
        AuthInterceptor.expectedRevision: revision,
      }),
    );
    return _confirmStatus(revision, SafetyBoxPinStatus.notSet);
  });
}
