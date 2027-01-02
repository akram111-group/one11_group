import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'real_estate_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class RealEstateRemoteDataSource {
  @factoryMethod
  factory RealEstateRemoteDataSource(Dio dio, Configuration configuration) =>
      _RealEstateRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('properties')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> listings(
    @Query('country') String? country,
    @Query('page') int page,
    @Query('per_page') int perPage,
  );
  @GET('properties/{slug}')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> detail(@Path('slug') String slug);
}
