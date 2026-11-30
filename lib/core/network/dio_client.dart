import 'package:dio/dio.dart';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/network/interceptors/error_interceptor.dart';
import 'package:app/core/network/interceptors/logging_interceptor.dart';
import 'package:app/core/network/interceptors/retry_interceptor.dart';

/// Creates and configures the application [Dio] instance.
Dio createDioClient({
  required AppConfig config,
  required AppLogger logger,
  List<Interceptor> additionalInterceptors = const [],
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    LoggingInterceptor(logger: logger),
    ErrorInterceptor(),
    RetryInterceptor(dio: dio),
    ...additionalInterceptors,
  ]);

  return dio;
}
