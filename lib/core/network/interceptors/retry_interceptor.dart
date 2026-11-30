import 'package:dio/dio.dart';

/// Retries idempotent requests up to [_maxRetries] times with exponential
/// back-off. Only retries on network errors or 5xx responses.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    int maxRetries = 3,
    Duration initialDelay = const Duration(milliseconds: 500),
  })  : _dio = dio,
        _maxRetries = maxRetries,
        _initialDelay = initialDelay;

  final Dio _dio;
  final int _maxRetries;
  final Duration _initialDelay;

  static const _retryKey = 'retry_count';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final retries = (err.requestOptions.extra[_retryKey] as int?) ?? 0;

    if (!_shouldRetry(err) || retries >= _maxRetries) {
      handler.next(err);
      return;
    }

    final delay = _initialDelay * (1 << retries);
    await Future<void>.delayed(delay);

    final options = err.requestOptions
      ..extra[_retryKey] = retries + 1;

    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _shouldRetry(DioException err) {
    return switch (err.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout =>
        true,
      DioExceptionType.badResponse =>
        (err.response?.statusCode ?? 0) >= 500,
      _ => false,
    };
  }
}
