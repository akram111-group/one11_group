import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../../core/data/models/base_response.dart';
import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'community_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class CommunityRemoteDataSource {
  @factoryMethod
  factory CommunityRemoteDataSource(Dio dio, Configuration configuration) =>
      _CommunityRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );
  @GET('user-community/nationalities')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> nationalities();
  @GET('user-community/browse')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> browse();
  @GET('user-community/communities')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> communities(
    @Query('nationality') String nationality,
  );
  @POST('user-community/join')
  @MultiPart()
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> join(@Body() FormData fields);
}
