import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'calculator_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class CalculatorRemoteDataSource {
  @factoryMethod
  factory CalculatorRemoteDataSource(Dio dio, Configuration configuration) =>
      _CalculatorRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('program-calculator/programs')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> programmes();
  @GET('program-calculator/nationality')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> nationalities();
  @POST('program-calculator')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> calculate(@Body() Map<String, dynamic> body);

  @GET('export/service/program-calculator')
  @DioResponseType(ResponseType.stream)
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> exportPdf(
    @Queries() Map<String, dynamic> query,
  );
}
