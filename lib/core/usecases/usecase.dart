import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app/core/error/failures.dart';

/// Contract for all use-cases that accept [Params] and return [Type].
abstract interface class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

/// Sentinel class for use-cases that take no parameters.
class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
