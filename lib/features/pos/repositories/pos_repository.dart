import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository contract for POS checkout operations.
abstract interface class PosRepository {
  ResultFuture<SaleModel> checkout(CheckoutRequest request);
}

class PosRepositoryImpl implements PosRepository {
  const PosRepositoryImpl(this._localDataSource);

  final PosLocalDataSource _localDataSource;

  @override
  ResultFuture<SaleModel> checkout(CheckoutRequest request) async {
    try {
      final sale = await _localDataSource.checkout(request);
      return Right(sale);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
