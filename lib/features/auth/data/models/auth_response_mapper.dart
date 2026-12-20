import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/models/session_tokens.dart';

abstract final class AuthResponseMapper {
  static Future<BaseResponse<dynamic>> success(
    Future<HttpResponse<BaseResponse<dynamic>>> request,
  ) async {
    try {
      final response = await request;
      final body = response.data;
      if (response.response.statusCode != 200 ||
          body.message == null ||
          body.message!.trim().isEmpty ||
          body.error != null ||
          body.errorsMessage != null) {
        throw const FormatException('Unexpected authentication response');
      }
      return body;
    } on TypeError {
      throw const FormatException('Unexpected authentication response');
    } on DioException catch (error) {
      final body = error.response?.data;
      if (error.response?.statusCode == 400 &&
          body is Map &&
          body['data'] == 503) {
        // Retain actionable guidance without returning Twilio diagnostics to UI.
        throw DioException.badResponse(
          statusCode: 400,
          requestOptions: error.requestOptions,
          response: Response<dynamic>(
            requestOptions: error.requestOptions,
            statusCode: 400,
            data: {
              'message':
                  'SMS OTP is currently unavailable. Please use your email address instead.',
            },
          ),
        );
      }
      rethrow;
    }
  }

  static SessionTokens tokens(BaseResponse<dynamic> response) {
    final data = response.data;
    if (data is! Map ||
        data['token'] is! String ||
        (data['token'] as String).trim().isEmpty) {
      throw const FormatException(
        'A verified authentication token is required',
      );
    }
    return SessionTokens(accessToken: data['token'] as String);
  }
}
