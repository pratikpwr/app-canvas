/// Thrown when the remote data source returns a non-2xx response.
class ServerException implements Exception {
  const ServerException({this.message = 'Server error occurred', this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ServerException($statusCode): $message';
}

/// Thrown when a local cache read/write fails.
class CacheException implements Exception {
  const CacheException({this.message = 'Cache error occurred'});

  final String message;

  @override
  String toString() => 'CacheException: $message';
}

/// Thrown when the network is unreachable.
class NetworkException implements Exception {
  const NetworkException({this.message = 'No internet connection'});

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

/// Thrown for authentication / authorization failures.
class AuthException implements Exception {
  const AuthException({this.message = 'Authentication failed'});

  final String message;

  @override
  String toString() => 'AuthException: $message';
}
