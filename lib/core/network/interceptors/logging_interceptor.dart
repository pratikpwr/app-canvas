import 'package:dio/dio.dart';

import 'package:app/core/logging/app_logger.dart';

class LoggingInterceptor extends Interceptor {
  const LoggingInterceptor({required this.logger});

  final AppLogger logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    logger.debug('→ ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    logger.debug('← ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    logger.warning(
      '✗ ${err.requestOptions.method} ${err.requestOptions.uri} — ${err.message}',
    );
    handler.next(err);
  }
}
