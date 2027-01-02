import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'services_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class ServicesRemoteDataSource {
  @factoryMethod
  factory ServicesRemoteDataSource(Dio dio, Configuration configuration) =>
      _ServicesRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('services/{slug}')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> detail(@Path('slug') String slug);

  @GET('active-country-dictionaries')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> dictionary();

  @GET('services/category')
  Future<HttpResponse<dynamic>> categories(
    @CancelRequest() CancelToken? cancelToken,
  );

  // Without limit the API returns the entire filtered catalogue.
  @GET('services')
  Future<HttpResponse<dynamic>> services(
    @Query('search') String? search,
    @Query('category') String? category,
    @Query('fresh') int? fresh,
    @CancelRequest() CancelToken? cancelToken,
  );
}
