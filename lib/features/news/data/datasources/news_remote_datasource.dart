import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'news_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class NewsRemoteDataSource {
  @factoryMethod
  factory NewsRemoteDataSource(Dio dio, Configuration configuration) =>
      _NewsRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('active-news')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> articles(@Query('card') int card);

  @GET('news-categories-list')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> categories();

  @GET('news/{id}')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> article(@Path('id') String id);
}
