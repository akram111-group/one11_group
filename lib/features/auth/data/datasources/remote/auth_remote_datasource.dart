import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../../core/data/models/base_response.dart';
import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'auth_remote_datasource.g.dart';

abstract class AuthRemoteDataSource {
  Future<HttpResponse<BaseResponse<dynamic>>> logout();
  Future<HttpResponse<BaseResponse<dynamic>>> register(FormData formData);
  Future<HttpResponse<BaseResponse<dynamic>>> login(
    Map<String, dynamic> request,
  );
  Future<HttpResponse<BaseResponse<dynamic>>> verifyOtp(
    Map<String, dynamic> request,
  );
  Future<HttpResponse<BaseResponse<dynamic>>> resendOtp(
    Map<String, dynamic> request,
  );
}

@LazySingleton(as: AuthRemoteDataSource)
@RestApi(baseUrl: '')
abstract class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  @factoryMethod
  factory AuthRemoteDataSourceImpl(Dio dio, Configuration configuration) =>
      _AuthRemoteDataSourceImpl(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @override
  @GET('logout')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> logout();

  @override
  @MultiPart()
  @POST('register')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> register(
    @Body() FormData formData,
  );

  @override
  @POST('login')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> login(
    @Body() Map<String, dynamic> request,
  );

  @override
  @PUT('verify-otp')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> verifyOtp(
    @Body() Map<String, dynamic> request,
  );

  @override
  @PUT('resend-otp')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> resendOtp(
    @Body() Map<String, dynamic> request,
  );
}
