import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:atlasims/features/inventory/repositories/inventory_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository contract for inventory adjustments and audited stock movements.
abstract interface class InventoryRepository {
  ResultFuture<List<StockMovementModel>> getStockMovements({
    int? productId,
    int limit = 200,
  });

  ResultFuture<StockMovementModel> adjustStock({
    required int productId,
    required StockAdjustmentType adjustmentType,
    required int quantity,
    required String reason,
  });
}

class InventoryRepositoryImpl implements InventoryRepository {
  const InventoryRepositoryImpl(this._localDataSource);

  final InventoryLocalDataSource _localDataSource;

  @override
  ResultFuture<List<StockMovementModel>> getStockMovements({
    int? productId,
    int limit = 200,
  }) async {
    try {
      final movements = await _localDataSource.getStockMovements(
        productId: productId,
        limit: limit,
      );
      return Right(movements);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<StockMovementModel> adjustStock({
    required int productId,
    required StockAdjustmentType adjustmentType,
    required int quantity,
    required String reason,
  }) async {
    try {
      final movement = await _localDataSource.adjustStock(
        productId: productId,
        adjustmentType: adjustmentType,
        quantity: quantity,
        reason: reason,
      );
      return Right(movement);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
