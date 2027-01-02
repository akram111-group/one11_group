import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/registration_details.dart';
import '../../domain/entities/registration_result.dart';
import '../../domain/repositories/registration_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../models/registration_request_model.dart';

@LazySingleton(as: RegistrationRepository)
class RegistrationRepositoryImpl extends BaseRepositoryImpl
    implements RegistrationRepository {
  RegistrationRepositoryImpl(this.remote);
  final AuthRemoteDataSource remote;

  @override
  Future<Either<Failure, RegistrationResult>> register(
    RegistrationDetails details,
  ) async {
    final result = await request<RegistrationResult>(() async {
      final birthDate = details.dateOfBirth;
      final model = RegistrationRequestModel(
        name: details.firstName.trim(),
        lastName: details.lastName.trim(),
        email: details.email.trim(),
        areaCode: details.callingCode.replaceFirst(RegExp(r'^\+'), ''),
        mobile: details.nationalNumber,
        dob:
            '${birthDate.year.toString().padLeft(4, '0')}-'
            '${birthDate.month.toString().padLeft(2, '0')}-'
            '${birthDate.day.toString().padLeft(2, '0')}',
        password: details.password,
        passwordConfirmation: details.passwordConfirmation,
        nationality: details.nationality,
      );
      final fields = model.toJson()..removeWhere((key, value) => value == null);
      final form = FormData.fromMap(fields);
      if (details.profileImage case final file?) {
        final int length;
        try {
          length = await file.length();
        } on Exception {
          throw const FormatException('Registration image is not readable');
        }
        form.files.add(
          MapEntry(
            'profileImage',
            MultipartFile.fromStream(
              file.readAsByteStream,
              length,
              filename: file.name,
            ),
          ),
        );
      }
      final response = await _register(form);
      if (response.response.statusCode != 200 ||
          response.data.message == null ||
          response.data.message!.trim().isEmpty ||
          response.data.errorsMessage != null ||
          response.data.error != null) {
        throw const FormatException('Unexpected registration response');
      }
      return const RegistrationCreated();
    });
    return result.leftMap((failure) {
      // These documented 400s contain raw upload/DB/notification exceptions.
      if (failure is ServerFailure && failure.statusCode == 400) {
        return const ServerFailure(
          errorCode: ServerErrorCode.serverError,
          statusCode: 400,
        );
      }
      return failure;
    });
  }

  Future<HttpResponse<BaseResponse<dynamic>>> _register(FormData form) async {
    try {
      return await remote.register(form);
    } on TypeError {
      // An unexpected body type/null from the generated JSON decoder is an
      // invalid API response, not a successful account creation.
      throw const FormatException('Unexpected registration response');
    }
  }

  // UAE PASS is a separate contract and must not call manual registration.
  @override
  Future<Either<Failure, RegistrationResult>> registerWithUaePass({
    required bool acceptedTerms,
  }) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
