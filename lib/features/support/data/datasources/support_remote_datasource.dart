import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'support_remote_datasource.g.dart';

abstract class SupportRemoteDataSource {
  Future<HttpResponse<dynamic>> tickets(
    int page,
    int perPage,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> submitTicket(
    Map<String, dynamic> fields,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> submitTicketWithScreenshot(
    FormData formData,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> ticket(String id, Map<String, dynamic> session);
  Future<HttpResponse<dynamic>> screenshot(
    String id,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> reply(
    String id,
    FormData formData,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> markRead(
    String id,
    Map<String, dynamic> session,
  );
  Future<HttpResponse<dynamic>> attachment(
    String id,
    String messageId,
    Map<String, dynamic> session,
  );
}

@LazySingleton(as: SupportRemoteDataSource)
@RestApi(baseUrl: '')
abstract class SupportRemoteDataSourceImpl implements SupportRemoteDataSource {
  @factoryMethod
  factory SupportRemoteDataSourceImpl(Dio dio, Configuration configuration) =>
      _SupportRemoteDataSourceImpl(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @override
  @GET('mobile/support/tickets')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> tickets(
    @Query('page') int page,
    @Query('per_page') int perPage,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @POST('mobile/support/tickets')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> submitTicket(
    @Body() Map<String, dynamic> fields,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @MultiPart()
  @POST('mobile/support/tickets')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> submitTicketWithScreenshot(
    @Body() FormData formData,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @GET('mobile/support/tickets/{id}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> ticket(
    @Path('id') String id,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @GET('mobile/support/tickets/{id}/screenshot')
  @DioResponseType(ResponseType.stream)
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> screenshot(
    @Path('id') String id,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @MultiPart()
  @POST('mobile/support/tickets/{id}/messages')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> reply(
    @Path('id') String id,
    @Body() FormData formData,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @POST('mobile/support/tickets/{id}/read')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> markRead(
    @Path('id') String id,
    @Extras() Map<String, dynamic> session,
  );

  @override
  @GET('mobile/support/tickets/{id}/messages/{messageId}/attachment')
  @DioResponseType(ResponseType.stream)
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> attachment(
    @Path('id') String id,
    @Path('messageId') String messageId,
    @Extras() Map<String, dynamic> session,
  );
}
