import 'package:equatable/equatable.dart';

/// Base sealed failure type. Use exhaustive switch to handle all cases.
///
/// ```dart
/// result.fold(
///   (failure) => switch (failure) {
///     ServerFailure(:final message) => showError(message),
///     NetworkFailure()              => showOffline(),
///     CacheFailure()                => showCacheError(),
///     AuthFailure()                 => redirectToLogin(),
///     UnknownFailure()              => showGenericError(),
///     ValidationFailure(:final message) => showError(message),
///     NotFoundFailure(:final message)   => showError(message),
///   },
///   (data) => display(data),
/// );
/// ```
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object> get props => [message];
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error occurred']);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache error occurred']);
}

final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'An unknown error occurred']);
}

/// Input does not agree with a schema or a rule. The [message] tells what to
/// change. The agent reads this message and corrects its next call.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The requested item does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}
