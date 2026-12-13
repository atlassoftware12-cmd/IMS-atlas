/// Base class for all data-layer exceptions in AtlasIMS.
abstract class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => '$runtimeType(message: $message, code: $code)';
}

/// Thrown when a SQLite database query, insert, update, or transaction fails.
class LocalDatabaseException extends AppException {
  const LocalDatabaseException(super.message, {super.code, super.cause});
}

/// Thrown when a remote HTTP request fails.
class ServerException extends AppException {
  const ServerException(super.message, {super.code, super.cause});
}

/// Thrown when reading or writing local preferences or secure storage fails.
class CacheException extends AppException {
  const CacheException(super.message, {super.code, super.cause});
}

/// Thrown when domain or input validation fails.
class ValidationException extends AppException {
  const ValidationException(super.message, {super.code, super.cause});
}

/// Thrown when a requested entity (product, category, sale) does not exist.
class NotFoundException extends AppException {
  const NotFoundException(super.message, {super.code, super.cause});
}

/// Thrown when a unique constraint (barcode, SKU, invoice number) is violated.
class DuplicateEntryException extends AppException {
  const DuplicateEntryException(super.message, {super.code, super.cause});
}

/// Thrown when requested quantity exceeds available stock.
class InsufficientStockException extends AppException {
  const InsufficientStockException(super.message, {super.code, super.cause});
}
