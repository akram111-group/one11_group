import 'package:dio/dio.dart';

import '../../../../presentation/blocs/auth/auth_cubit.dart';
import '../../storage/token_storage.dart';

/// Uses only the One11 API origin/path; tokens are never attached to third-party URLs.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage, this._auth, this._baseUrl);
  final TokenStorage _storage;
  final AuthCubit _auth;
  final String _baseUrl;
  static const skipAuth = 'one11_skip_auth';
  static const requiresAuth = 'one11_requires_auth';

  /// Opt-in binding for destructive operations resolved from a current profile.
  static const expectedRevision = 'one11_expected_auth_revision';
  static const _revisionKey = 'one11_auth_revision';
  static const _tokenKey = 'one11_auth_token';

  bool _isApi(Uri uri) {
    final base = Uri.parse(_baseUrl);
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return uri.scheme == base.scheme &&
        uri.host == base.host &&
        uri.port == base.port &&
        (uri.path == base.path || uri.path.startsWith(path));
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isApi(options.uri) || options.extra[skipAuth] == true) {
      handler.next(options);
      return;
    }
    try {
      final expected = options.extra[expectedRevision];
      bool sessionChanged() => expected is int && expected != _auth.revision;
      void cancel() => handler.reject(
        DioException(requestOptions: options, type: DioExceptionType.cancel),
      );
      if (sessionChanged()) {
        cancel();
        return;
      }
      final revision = _auth.revision;
      final tokens = await _storage.read();
      if (sessionChanged()) {
        cancel();
        return;
      }
      // Caller-supplied credentials are intentionally left to that API contract.
      final hasAuthorization = options.headers.keys.any(
        (key) => key.toLowerCase() == 'authorization',
      );
      if (!hasAuthorization && tokens != null && !tokens.isExpired) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
        options.extra[_revisionKey] = revision;
        options.extra[_tokenKey] = tokens.accessToken;
      } else if (!hasAuthorization && options.extra[requiresAuth] == true) {
        if (tokens != null && tokens.isExpired) {
          await _auth.expireIfCurrent(revision, tokens.accessToken);
        }
        handler.reject(
          DioException.badResponse(
            statusCode: 401,
            requestOptions: options,
            response: Response<void>(requestOptions: options, statusCode: 401),
          ),
        );
        return;
      }
      handler.next(options);
    } on Exception catch (error, stack) {
      handler.reject(
        DioException(requestOptions: options, error: error, stackTrace: stack),
      );
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final revision = err.requestOptions.extra[_revisionKey];
    final token = err.requestOptions.extra[_tokenKey];
    if (err.response?.statusCode == 401 && revision is int && token is String) {
      try {
        await _auth.expireIfCurrent(revision, token);
      } on Exception {
        // Preserve the original HTTP failure if storage is unavailable.
      }
    }
    handler.next(err);
  }
}
