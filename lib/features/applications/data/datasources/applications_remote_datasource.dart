import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'applications_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class ApplicationsRemoteDataSource {
  @factoryMethod
  factory ApplicationsRemoteDataSource(Dio dio, Configuration configuration) =>
      _ApplicationsRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('applications')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> applications(
    @Extras() Map<String, dynamic> session,
  );
  @GET('applications/{id}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> detail(
    @Path('id') int id,
    @Extras() Map<String, dynamic> session,
  );

  @GET('whitepages/{id}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> tasks(
    @Path('id') int id,
    @Extras() Map<String, dynamic> session,
  );

  @GET('forms/{form}/questions/{stage}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> programmeQuestions(
    @Path('form') int form,
    @Path('stage') int stage,
    @Extras() Map<String, dynamic> session,
  );

  @GET('payments')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> payments(
    @Extras() Map<String, dynamic> session,
  );
}
