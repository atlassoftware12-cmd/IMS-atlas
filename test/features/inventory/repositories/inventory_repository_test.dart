import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:atlasims/features/inventory/repositories/inventory_local_data_source.dart';
import 'package:atlasims/features/inventory/repositories/inventory_repository.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;
  late ProductLocalDataSource productDataSource;
  late InventoryRepository inventoryRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await dbService.init();
    productDataSource = ProductLocalDataSourceImpl(dbService);
    inventoryRepository =
        InventoryRepositoryImpl(InventoryLocalDataSourceImpl(dbService));
  });

  tearDown(() async {
    await dbService.close();
  });

  test('records restock, decrease, and exact stocktake movements accurately',
      () async {
    final now = DateTime.now().toIso8601String();
    final product = await productDataSource.createProduct(
      ProductModel(
        name: 'Milk 1L',
        sellingPriceMinor: 12000,
        stockQuantity: 10,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // 1. Restock +5 -> 15
    final restockRes = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.restock,
      quantity: 5,
      reason: 'Morning delivery',
    );
    expect(restockRes.isRight(), isTrue);
    final m1 = restockRes.getOrElse(() => throw StateError('expected movement'));
    expect(m1.previousQuantity, 10);
    expect(m1.newQuantity, 15);
    expect(m1.quantityChanged, 5);
    expect(m1.transactionType, 'RESTOCK');

    // 2. Damage -3 -> 12
    final damageRes = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.damage,
      quantity: 3,
      reason: 'Leaking cartons',
    );
    expect(damageRes.isRight(), isTrue);
    final m2 = damageRes.getOrElse(() => throw StateError('expected movement'));
    expect(m2.previousQuantity, 15);
    expect(m2.newQuantity, 12);
    expect(m2.quantityChanged, -3);

    // 3. Reject reduction below 0
    final invalidRes = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.decrease,
      quantity: 50,
      reason: 'Over-reduction test',
    );
    expect(invalidRes.isLeft(), isTrue);
    invalidRes.fold(
      (f) => expect(f, isA<InsufficientStockFailure>()),
      (_) => fail('Expected InsufficientStockFailure'),
    );

    // 4. Reject empty reason
    final noReasonRes = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.restock,
      quantity: 2,
      reason: '   ',
    );
    expect(noReasonRes.isLeft(), isTrue);
    noReasonRes.fold(
      (f) => expect(f, isA<ValidationFailure>()),
      (_) => fail('Expected ValidationFailure'),
    );

    // Verify full product movement audit trail (INITIAL_STOCK + RESTOCK + DAMAGE = 3)
    final historyRes = await inventoryRepository.getStockMovements(
      productId: product.id!,
    );
    final history = historyRes.getOrElse(() => []);
    expect(history.length, 3);
  });

  test('restock is accepted when stock is negative after an oversell',
      () async {
    final now = DateTime.now().toIso8601String();
    final product = await productDataSource.createProduct(
      ProductModel(
        name: 'Eggs',
        sellingPriceMinor: 1500,
        stockQuantity: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final db = await dbService.database;
    await db.update(
      'products',
      {'stock_quantity': -3},
      where: 'id = ?',
      whereArgs: [product.id],
    );

    final restock = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.restock,
      quantity: 2,
      reason: 'Partial delivery',
    );
    final m = restock.getOrElse(() => throw StateError('expected movement'));
    expect(m.previousQuantity, -3);
    expect(m.newQuantity, -1);

    // Further manual reductions are still blocked while below zero.
    final damage = await inventoryRepository.adjustStock(
      productId: product.id!,
      adjustmentType: StockAdjustmentType.damage,
      quantity: 1,
      reason: 'Broken',
    );
    damage.fold(
      (f) => expect(f, isA<InsufficientStockFailure>()),
      (_) => fail('Expected InsufficientStockFailure'),
    );
  });
}
