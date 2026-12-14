import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:sqflite/sqflite.dart';

/// Local SQLite data source for audited stock adjustments and movement history.
abstract interface class InventoryLocalDataSource {
  Future<List<StockMovementModel>> getStockMovements({
    int? productId,
    int limit = 200,
  });

  Future<StockMovementModel> adjustStock({
    required int productId,
    required StockAdjustmentType adjustmentType,
    required int quantity,
    required String reason,
  });
}

class InventoryLocalDataSourceImpl implements InventoryLocalDataSource {
  const InventoryLocalDataSourceImpl(this._databaseService);

  final DatabaseService _databaseService;

  @override
  Future<List<StockMovementModel>> getStockMovements({
    int? productId,
    int limit = 200,
  }) async {
    try {
      final db = await _databaseService.database;
      final whereSql = productId != null ? 'WHERE sm.product_id = ?' : '';
      final args = <Object?>[
        ?productId,
        limit,
      ];

      final rows = await db.rawQuery('''
        SELECT sm.*, p.name AS product_name
        FROM ${DatabaseTables.stockMovements} sm
        LEFT JOIN ${DatabaseTables.products} p ON sm.product_id = p.id
        $whereSql
        ORDER BY sm.created_at DESC, sm.id DESC
        LIMIT ?
      ''', args);

      return rows.map(StockMovementModel.fromMap).toList();
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to load stock movement history.',
        cause: error,
      );
    }
  }

  @override
  Future<StockMovementModel> adjustStock({
    required int productId,
    required StockAdjustmentType adjustmentType,
    required int quantity,
    required String reason,
  }) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw const ValidationException('Reason is required for stock adjustments.');
    }
    if (quantity < 0) {
      throw const ValidationException('Quantity cannot be negative.');
    }
    if (adjustmentType != StockAdjustmentType.setExact && quantity == 0) {
      throw const ValidationException('Adjustment quantity must be greater than zero.');
    }

    try {
      return await _databaseService.runInTransaction((txn) async {
        final rows = await txn.query(
          DatabaseTables.products,
          columns: ['id', 'name', 'stock_quantity'],
          where: 'id = ?',
          whereArgs: [productId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw NotFoundException('Product #$productId was not found.');
        }

        final row = rows.first;
        final productName = row['name'] as String;
        final prevQty = (row['stock_quantity'] as num).toInt();

        final nextQty = switch (adjustmentType) {
          StockAdjustmentType.restock ||
          StockAdjustmentType.customerReturn =>
            prevQty + quantity,
          StockAdjustmentType.decrease ||
          StockAdjustmentType.damage =>
            prevQty - quantity,
          StockAdjustmentType.setExact => quantity,
        };

        // Stock can already be negative after an allowed oversell. Restocks
        // must still be accepted then; only manual reductions are blocked.
        final isReduction = nextQty < prevQty;
        if (nextQty < 0 && isReduction) {
          throw InsufficientStockException(
            'Cannot reduce "$productName" below 0 (current stock: $prevQty).',
          );
        }

        final now = DateTime.now().toIso8601String();
        final delta = nextQty - prevQty;

        await txn.update(
          DatabaseTables.products,
          {
            'stock_quantity': nextQty,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [productId],
        );

        final movementId = await txn.insert(DatabaseTables.stockMovements, {
          'product_id': productId,
          'previous_quantity': prevQty,
          'new_quantity': nextQty,
          'quantity_changed': delta,
          'transaction_type': adjustmentType.transactionType,
          'reason': trimmedReason,
          'reference_id': null,
          'created_at': now,
        });

        return StockMovementModel(
          id: movementId,
          productId: productId,
          productName: productName,
          previousQuantity: prevQty,
          newQuantity: nextQty,
          quantityChanged: delta,
          transactionType: adjustmentType.transactionType,
          reason: trimmedReason,
          createdAt: now,
        );
      });
    } on AppException {
      rethrow;
    } on DatabaseException catch (error) {
      throw LocalDatabaseException(
        'Failed to adjust stock for product #$productId.',
        cause: error,
      );
    }
  }
}
