import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'suggestion_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class SuggestionRemoteDataSource {
  @factoryMethod
  factory SuggestionRemoteDataSource(Dio dio, Configuration configuration) =>
      _SuggestionRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @POST('submit-suggestion')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> submit(@Body() Map<String, dynamic> fields);
}
