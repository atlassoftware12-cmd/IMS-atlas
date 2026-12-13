import 'package:atlasims/core/error/failures.dart';
import 'package:dartz/dartz.dart';

/// Asynchronous operation returning either a [Failure] or a value of type [T].
typedef ResultFuture<T> = Future<Either<Failure, T>>;

/// Asynchronous void operation returning either a [Failure] or `Unit`.
typedef ResultVoid = Future<Either<Failure, Unit>>;

/// Canonical JSON/SQLite row map.
typedef DataMap = Map<String, dynamic>;
