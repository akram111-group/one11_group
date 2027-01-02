import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/password_recovery_repository.dart';

/// Owns an isolated, memory-only recovery session. Never uses global auth state.
class PasswordRecoveryRepositoryImpl extends BaseRepositoryImpl
    implements PasswordRecoveryRepository {
  PasswordRecoveryRepositoryImpl(this._dio);
  final Dio _dio;
  SignInVerificationRequired? _destination;
  String? _token;
  bool _disposed = false;

  @override
  Future<Either<Failure, T>> request<T>(Future<T> Function() body) async {
    final result = await super.request(body);
    return result.leftMap((failure) {
      if (failure is ServerFailure &&
          failure.statusCode == 400 &&
          (failure.message?.contains('Twilio') ?? false)) {
        return const ServerFailure(
          errorCode: ServerErrorCode.serviceUnavailable,
          statusCode: 400,
        );
      }
      return failure;
    });
  }

  Map<String, dynamic> get _identifier => {
    'username': _destination!.username,
    if (_destination!.areaCode != null) 'areaCode': _destination!.areaCode,
  };

  Future<Map<String, dynamic>> _send(
    String path,
    Map<String, dynamic> body,
  ) async {
    if (_disposed) throw const FormatException('Recovery session closed');
    final response = await _dio.put<dynamic>(
      path,
      data: body,
      options: Options(
        followRedirects: false,
        headers: {'Accept': 'application/json'},
      ),
    );
    if (_disposed) throw const FormatException('Recovery session closed');
    final data = response.data;
    if (response.statusCode != 200 ||
        data is! Map<String, dynamic> ||
        data['message'] is! String ||
        (data['message'] as String).trim().isEmpty ||
        data['errors'] != null ||
        data['error'] != null) {
      throw const FormatException('Unexpected recovery response');
    }
    return data;
  }

  @override
  Future<Either<Failure, Unit>> requestCode(
    SignInVerificationRequired destination,
  ) => request(() async {
    _token = null;
    _destination = null;
    if (!destination.isValid) {
      throw const FormatException('Invalid destination');
    }
    // Set the destination only after a confirmed successful send.
    final response = await _send('forgot-password', {
      'username': destination.username,
      if (destination.areaCode != null) 'areaCode': destination.areaCode,
    });
    if (response['data'] != null) {
      throw const FormatException('Unexpected response');
    }
    _destination = destination;
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> resend() => request(() async {
    if (_destination == null || _token != null) {
      throw const FormatException('No pending challenge');
    }
    final response = await _send('resend-otp', _identifier);
    if (response['data'] != null) {
      throw const FormatException('Unexpected response');
    }
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> verify(String code) => request(() async {
    if (_destination == null || !RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      throw const FormatException('Invalid code');
    }
    _token = null;
    final response = await _send('verify-otp', {
      ..._identifier,
      'otp': code,
      'type': 'resetPassword',
    });
    final data = response['data'];
    if (data is! Map ||
        data['token'] is! String ||
        (data['token'] as String).trim().isEmpty) {
      throw const FormatException('A verified recovery token is required');
    }
    _token = data['token'] as String;
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> changePassword(
    String password,
    String confirmation,
  ) => request(() async {
    if (_token == null ||
        password != confirmation ||
        password.length < 8 ||
        password.length > 100 ||
        !RegExp('[a-z]').hasMatch(password) ||
        !RegExp('[A-Z]').hasMatch(password) ||
        !RegExp('[0-9]').hasMatch(password)) {
      throw const FormatException(
        'Verified session and valid matching passwords required',
      );
    }
    final response = await _send('reset-password', {
      ..._identifier,
      'password': password,
      'password_confirmation': confirmation,
    });
    if (response['data'] != null) {
      throw const FormatException('Unexpected response');
    }
    _token = null;
    _destination = null;
    return unit;
  });

  @override
  void clearVerification({required bool keepDestination}) {
    _token = null;
    if (!keepDestination) _destination = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _token = null;
    _destination = null;
    _dio.close(force: true);
  }
}
