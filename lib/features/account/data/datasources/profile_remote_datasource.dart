import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../../core/data/models/base_response.dart';
import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'profile_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class ProfileRemoteDataSource {
  @factoryMethod
  factory ProfileRemoteDataSource(Dio dio, Configuration configuration) =>
      _ProfileRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('profile')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> getProfile();

  @DELETE('users/{id}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> deleteOwnAccount(
    @Path('id') int id,
    @Extras() Map<String, dynamic> session,
  );

  @PUT('change-password')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> changePassword(
    @Body() Map<String, dynamic> fields,
  );

  @POST('change-pin')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> changePin(
    @Body() Map<String, dynamic> fields,
  );

  @GET('verify-pin-reset')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> confirmPinReset(
    @Query('token') String token,
    @Extras() Map<String, dynamic> session,
  );

  @POST('profile/nationality')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> saveVisaNationality(
    @Body() Map<String, dynamic> fields,
  );

  @POST('create-pin')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> createPin(
    @Body() Map<String, dynamic> fields,
  );

  @POST('profile')
  @MultiPart()
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> updateProfile(
    @Body() FormData fields,
  );
}
