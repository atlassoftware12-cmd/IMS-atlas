import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;
  late ProductRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await dbService.init();
    repository = ProductRepositoryImpl(ProductLocalDataSourceImpl(dbService));
  });

  tearDown(() async {
    await dbService.close();
  });

  ProductModel buildProduct({
    String name = 'Coke 500ml',
    String? sku = 'COK-500',
    String? barcode = '8901234567890',
    int purchasePriceMinor = 8000,
    int sellingPriceMinor = 10000,
    int stockQuantity = 20,
    int minStockLevel = 5,
  }) {
    final now = DateTime.now().toIso8601String();
    return ProductModel(
      name: name,
      sku: sku,
      barcode: barcode,
      categoryId: 2,
      purchasePriceMinor: purchasePriceMinor,
      sellingPriceMinor: sellingPriceMinor,
      stockQuantity: stockQuantity,
      minStockLevel: minStockLevel,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('creates product, fetches by exact barcode, and rejects duplicate barcode',
      () async {
    final createdResult = await repository.createProduct(buildProduct());
    expect(createdResult.isRight(), isTrue);
    final created = createdResult.getOrElse(() => throw StateError('expected right'));
    expect(created.id, isNotNull);
    expect(created.categoryName, 'Beverages');

    // Exact barcode lookup succeeds
    final lookup = await repository.getProductByBarcode('8901234567890');
    expect(lookup.isRight(), isTrue);
    expect(
      lookup.getOrElse(() => throw StateError('expected right')).name,
      'Coke 500ml',
    );

    // Duplicate barcode rejected cleanly as DuplicateEntryFailure
    final duplicate = await repository.createProduct(
      buildProduct(name: 'Fake Coke', sku: 'COK-999'),
    );
    expect(duplicate.isLeft(), isTrue);
    duplicate.fold(
      (failure) => expect(failure, isA<DuplicateEntryFailure>()),
      (_) => fail('Expected DuplicateEntryFailure'),
    );

    // Initial stock movement audit row recorded
    final db = await dbService.database;
    final movements = await db.query(
      DatabaseTables.stockMovements,
      where: 'product_id = ?',
      whereArgs: [created.id],
    );
    expect(movements.length, 1);
    expect(movements.first['transaction_type'], 'INITIAL_STOCK');
    expect(movements.first['quantity_changed'], 20);
  });

  test('filters by low stock / out of stock and sorts by price', () async {
    await repository.createProduct(
      buildProduct(
        name: 'Wai Wai',
        sku: 'WW-01',
        barcode: '1111111111111',
        sellingPriceMinor: 2500,
        stockQuantity: 3,
        minStockLevel: 5,
      ),
    );
    await repository.createProduct(
      buildProduct(
        name: 'Biscuit',
        sku: 'BSC-01',
        barcode: '2222222222222',
        sellingPriceMinor: 5000,
        stockQuantity: 0,
        minStockLevel: 5,
      ),
    );
    await repository.createProduct(
      buildProduct(
        name: 'Juice 1L',
        sku: 'JUC-01',
        barcode: '3333333333333',
        sellingPriceMinor: 15000,
        stockQuantity: 30,
        minStockLevel: 5,
      ),
    );

    final lowStockRes = await repository.getProducts(
      const ProductFilter(stockFilter: ProductStockFilter.lowStock),
    );
    expect(
      lowStockRes.getOrElse(() => []).map((p) => p.name).toList(),
      ['Wai Wai'],
    );

    final outOfStockRes = await repository.getProducts(
      const ProductFilter(stockFilter: ProductStockFilter.outOfStock),
    );
    expect(
      outOfStockRes.getOrElse(() => []).map((p) => p.name).toList(),
      ['Biscuit'],
    );

    final sortedRes = await repository.getProducts(
      const ProductFilter(sortBy: ProductSortBy.priceDesc),
    );
    expect(
      sortedRes.getOrElse(() => []).map((p) => p.name).toList(),
      ['Juice 1L', 'Biscuit', 'Wai Wai'],
    );
  });

  test('removing product archives it and keeps sales & stock history',
      () async {
    final created = (await repository.createProduct(buildProduct()))
        .getOrElse(() => throw StateError('expected right'));

    final db = await dbService.database;
    final now = DateTime.now().toIso8601String();
    final saleId = await db.insert(DatabaseTables.sales, {
      'invoice_number': 'INV-TEST-001',
      'subtotal_minor': 10000,
      'discount_minor': 0,
      'tax_rate_bps': 0,
      'tax_minor': 0,
      'grand_total_minor': 10000,
      'paid_minor': 10000,
      'change_minor': 0,
      'payment_method': 'cash',
      'total_items': 1,
      'created_at': now,
    });
    await db.insert(DatabaseTables.saleItems, {
      'sale_id': saleId,
      'product_id': created.id,
      'product_name': created.name,
      'sku': created.sku,
      'barcode': created.barcode,
      'unit_price_minor': created.sellingPriceMinor,
      'quantity': 1,
      'line_total_minor': created.sellingPriceMinor,
    });

    final deleteRes = await repository.deleteProduct(created.id!);
    expect(deleteRes.isRight(), isTrue);

    final saleItems = await db.query(
      DatabaseTables.saleItems,
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    expect(saleItems.length, 1);
    expect(saleItems.first['product_name'], 'Coke 500ml');
    expect(saleItems.first['product_id'], created.id);

    // Stock movement history survives.
    final movements = await db.query(
      DatabaseTables.stockMovements,
      where: 'product_id = ?',
      whereArgs: [created.id],
    );
    expect(movements, isNotEmpty);

    // Hidden from catalog and barcode lookup.
    final list = (await repository.getProducts(const ProductFilter()))
        .getOrElse(() => []);
    expect(list.where((p) => p.id == created.id), isEmpty);
    final lookup = await repository.getProductByBarcode('8901234567890');
    expect(lookup.isLeft(), isTrue);

    // Barcode and SKU are free to reuse.
    final again = await repository.createProduct(buildProduct());
    expect(again.isRight(), isTrue);

    // Removing twice reports not found.
    final second = await repository.deleteProduct(created.id!);
    expect(second.isLeft(), isTrue);
  });

  test('updating a product never changes its stock', () async {
    final created = (await repository.createProduct(buildProduct()))
        .getOrElse(() => throw StateError('expected right'));

    // Simulate a sale happening while the edit form was open.
    final db = await dbService.database;
    await db.update(
      DatabaseTables.products,
      {'stock_quantity': 17},
      where: 'id = ?',
      whereArgs: [created.id],
    );

    final res = await repository.updateProduct(
      created.copyWith(name: 'Coke 500ml PET', sellingPriceMinor: 11000),
    );
    final updated = res.getOrElse(() => throw StateError('expected right'));
    expect(updated.name, 'Coke 500ml PET');
    expect(updated.sellingPriceMinor, 11000);
    expect(updated.stockQuantity, 17);
    expect(updated.createdAt, created.createdAt);

    final adjustments = await db.query(
      DatabaseTables.stockMovements,
      where: 'product_id = ? AND transaction_type = ?',
      whereArgs: [created.id, 'ADJUSTMENT'],
    );
    expect(adjustments, isEmpty);
  });
}
