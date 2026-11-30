import 'package:dio/dio.dart';

/// Attaches a Bearer token to every request and handles 401 token refresh.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Future<String?> Function() getToken,
    required Future<String?> Function() refreshToken,
  })  : _getToken = getToken,
        _refreshToken = refreshToken;

  final Future<String?> Function() _getToken;
  final Future<String?> Function() _refreshToken;

  bool _isRefreshing = false;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401 || _isRefreshing) {
      handler.next(err);
      return;
    }

    _isRefreshing = true;
    try {
      final newToken = await _refreshToken();
      _isRefreshing = false;

      if (newToken == null || newToken.isEmpty) {
        handler.next(err);
        return;
      }

      err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
      final response = await err.requestOptions.extra['_dio']
          as Future<Response<dynamic>>;
      handler.resolve(await response);
    } on Exception {
      _isRefreshing = false;
      handler.next(err);
    }
  }
}
