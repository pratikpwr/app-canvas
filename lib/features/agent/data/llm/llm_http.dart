import 'package:dio/dio.dart';

import 'package:app/features/agent/domain/repositories/llm_client.dart';

/// Creates the [Dio] instance for model calls.
///
/// This instance has no logging interceptor. The request headers hold the
/// API key, and the key must not go into logs.
Dio createLlmDio() => Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        // A large mini app screen can take minutes to generate.
        receiveTimeout: const Duration(minutes: 5),
        sendTimeout: const Duration(seconds: 60),
        headers: {'content-type': 'application/json'},
        responseType: ResponseType.json,
      ),
    );

/// Sends [body] as JSON to [url] and returns the decoded JSON response.
///
/// Throws an [LlmException] with a message for the user if the call fails.
/// [readError] reads the provider error message from an error body.
Future<Map<String, dynamic>> postJson(
  Dio dio, {
  required String url,
  required Map<String, String> headers,
  required Map<String, dynamic> body,
  required String? Function(Object? body) readError,
  LlmCancelSignal? cancel,
}) async {
  final token = CancelToken();
  cancel?.addListener(() => token.cancel('Stopped by the user.'));
  try {
    final response = await dio.post<Object?>(
      url,
      data: body,
      options: Options(headers: headers),
      cancelToken: token,
    );
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const LlmException('The model sent a response that is not JSON.');
  } on DioException catch (e) {
    throw _toLlmException(e, readError);
  }
}

LlmException _toLlmException(
  DioException e,
  String? Function(Object? body) readError,
) {
  if (CancelToken.isCancel(e)) {
    return const LlmException('Stopped.');
  }
  final status = e.response?.statusCode;
  final detail = readError(e.response?.data);
  final message = switch (status) {
    400 => 'The model rejected the request.',
    401 || 403 => 'The API key is not correct, or it has no access to this '
        'model. Check it in Settings > AI model.',
    404 => 'The model or the endpoint does not exist. '
        'Check the model name and the base URL.',
    413 => 'The request is too large. Start a new chat.',
    429 => 'Rate limit reached. Wait a moment, then try again.',
    500 || 502 || 503 || 529 => 'The model service is busy. Try again soon.',
    null => switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.connectionError =>
          'Cannot connect. Check the internet connection.',
        DioExceptionType.receiveTimeout =>
          'The model took too long to answer. Try again.',
        _ => 'The request failed: ${e.message ?? e.type.name}.',
      },
    _ => 'The request failed with status $status.',
  };
  return LlmException(
    detail == null ? message : '$message ($detail)',
    statusCode: status,
  );
}
