import 'package:atlasims/core/error/exceptions.dart';
import 'package:equatable/equatable.dart';

/// Base failure returned in the Left side of [Either] across repositories.
abstract class Failure extends Equatable {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message, {super.code});
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.code});
}

class CacheFailure extends Failure {
  const CacheFailure(super.message, {super.code});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code});
}

class DuplicateEntryFailure extends Failure {
  const DuplicateEntryFailure(super.message, {super.code});
}

class InsufficientStockFailure extends Failure {
  const InsufficientStockFailure(super.message, {super.code});
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {super.code});
}

/// Converts a thrown [Object] into a domain-safe [Failure].
Failure mapExceptionToFailure(Object error) {
  if (error is DuplicateEntryException) {
    return DuplicateEntryFailure(error.message, code: error.code);
  }
  if (error is NotFoundException) {
    return NotFoundFailure(error.message, code: error.code);
  }
  if (error is InsufficientStockException) {
    return InsufficientStockFailure(error.message, code: error.code);
  }
  if (error is ValidationException) {
    return ValidationFailure(error.message, code: error.code);
  }
  if (error is LocalDatabaseException) {
    return DatabaseFailure(error.message, code: error.code);
  }
  if (error is CacheException) {
    return CacheFailure(error.message, code: error.code);
  }
  if (error is ServerException) {
    return ServerFailure(error.message, code: error.code);
  }
  return UnexpectedFailure(error.toString());
}
