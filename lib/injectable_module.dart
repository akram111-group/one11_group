import 'package:app_links/app_links.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/data/utils/app_settings.dart';
import 'core/data/utils/storage/token_storage.dart';
import 'core/data/utils/network/interceptor/auth_interceptor.dart';
import 'core/presentation/blocs/auth/auth_cubit.dart';

import 'core/data/utils/configuration.dart';

@module
abstract class InjectableModule {
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage();
  @lazySingleton
  ImagePicker get imagePicker => ImagePicker();
  @lazySingleton
  LocalAuthentication get localAuthentication => LocalAuthentication();
  @lazySingleton
  AppLinks get appLinks => AppLinks();

  @preResolve
  @lazySingleton
  Future<SharedPreferences> get preferences => SharedPreferences.getInstance();

  @lazySingleton
  Dio dio(
    Configuration configuration,
    AppSettings settings,
    TokenStorage tokens,
    AuthCubit auth,
  ) {
    final client = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
        // API contracts return JSON directly. Native automatic redirects skip
        // AuthInterceptor and could forward Bearer headers outside /api.
        followRedirects: false,
        connectTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          request.headers['Accept-Language'] = settings.language.code
              .toUpperCase();
          handler.next(request);
        },
      ),
    );
    client.interceptors.add(
      AuthInterceptor(tokens, auth, configuration.baseUrl),
    );
    return client;
  }
}
