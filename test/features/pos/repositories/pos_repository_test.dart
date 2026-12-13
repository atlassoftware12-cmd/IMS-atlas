import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/invoice_pdf_service.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/pos/repositories/pos_repository.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;
  late ProductLocalDataSource productDataSource;
  late PosRepository posRepository;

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
    posRepository = PosRepositoryImpl(PosLocalDataSourceImpl(dbService));
  });

  tearDown(() async {
    await dbService.close();
  });

  test('checkout commits sale, preserves prices, deducts stock, logs movement',
      () async {
    final now = DateTime.now().toIso8601String();
    final coke = await productDataSource.createProduct(
      ProductModel(
        name: 'Coke 500ml',
        barcode: '8900000000012',
        purchasePriceMinor: 8000,
        sellingPriceMinor: 10000,
        stockQuantity: 10,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final waiWai = await productDataSource.createProduct(
      ProductModel(
        name: 'Wai Wai',
        barcode: '8900000000029',
        purchasePriceMinor: 2000,
        sellingPriceMinor: 2500,
        stockQuantity: 15,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final result = await posRepository.checkout(
      CheckoutRequest(
        items: [
          CartItemModel(product: coke, quantity: 2), // 20000
          CartItemModel(product: waiWai, quantity: 3), // 7500
        ],
        discountMinor: 500, // 27000 taxable
        taxRateBps: 1000, // 10% = 2700
        paidMinor: 30000,
        paymentMethod: PaymentMethod.cash,
        allowNegativeStock: false,
      ),
    );

    expect(result.isRight(), isTrue);
    final sale = result.getOrElse(() => throw StateError('expected sale'));
    expect(sale.subtotalMinor, 27500);
    expect(sale.discountMinor, 500);
    expect(sale.taxMinor, 2700);
    expect(sale.grandTotalMinor, 29700);
    expect(sale.changeMinor, 300);
    expect(sale.totalItems, 5);
    expect(sale.items.length, 2);

    // Verify stock deducted accurately
    final updatedCoke = await productDataSource.getProductById(coke.id!);
    final updatedWaiWai = await productDataSource.getProductById(waiWai.id!);
    expect(updatedCoke.stockQuantity, 8);
    expect(updatedWaiWai.stockQuantity, 12);

    // Verify stock_movements logged SALE
    final db = await dbService.database;
    final movements = await db.query(
      DatabaseTables.stockMovements,
      where: 'transaction_type = ?',
      whereArgs: ['SALE'],
    );
    expect(movements.length, 2);

    // Verify invoice PDF generates validly
    const pdfService = InvoicePdfService();
    final pdfBytes = await pdfService.buildInvoicePdfBytes(
      sale: sale,
      storeName: 'ATLAS STORE',
    );
    expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
  });

  test('allowed oversell records true negative stock and movement', () async {
    final now = DateTime.now().toIso8601String();
    final item = await productDataSource.createProduct(
      ProductModel(
        name: 'Bread',
        barcode: '3330003330003',
        sellingPriceMinor: 6000,
        stockQuantity: 2,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final result = await posRepository.checkout(
      CheckoutRequest(
        items: [CartItemModel(product: item, quantity: 5)],
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 30000,
        paymentMethod: PaymentMethod.cash,
        allowNegativeStock: true,
      ),
    );
    expect(result.isRight(), isTrue);

    final after = await productDataSource.getProductById(item.id!);
    expect(after.stockQuantity, -3);

    final db = await dbService.database;
    final sale = await db.query(
      DatabaseTables.stockMovements,
      where: 'product_id = ? AND transaction_type = ?',
      whereArgs: [item.id, 'SALE'],
    );
    expect(sale.single['previous_quantity'], 2);
    expect(sale.single['new_quantity'], -3);
    expect(sale.single['quantity_changed'], -5);
  });

  test('checkout rejects a product removed while in the cart', () async {
    final now = DateTime.now().toIso8601String();
    final item = await productDataSource.createProduct(
      ProductModel(
        name: 'Old Stock',
        barcode: '4440004440004',
        sellingPriceMinor: 1000,
        stockQuantity: 5,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await productDataSource.deleteProduct(item.id!);

    final result = await posRepository.checkout(
      CheckoutRequest(
        items: [CartItemModel(product: item, quantity: 1)],
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 1000,
        paymentMethod: PaymentMethod.cash,
        allowNegativeStock: false,
      ),
    );
    result.fold(
      (failure) => expect(failure, isA<NotFoundFailure>()),
      (_) => fail('Expected NotFoundFailure'),
    );
  });

  test('insufficient stock rolls back entire checkout transaction', () async {
    final now = DateTime.now().toIso8601String();
    final itemA = await productDataSource.createProduct(
      ProductModel(
        name: 'Item A',
        barcode: '1110001110001',
        sellingPriceMinor: 5000,
        stockQuantity: 10,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final itemB = await productDataSource.createProduct(
      ProductModel(
        name: 'Item B',
        barcode: '2220002220002',
        sellingPriceMinor: 5000,
        stockQuantity: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final result = await posRepository.checkout(
      CheckoutRequest(
        items: [
          CartItemModel(product: itemA, quantity: 3),
          CartItemModel(product: itemB, quantity: 2), // exceeds stock 1
        ],
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 25000,
        paymentMethod: PaymentMethod.cash,
        allowNegativeStock: false,
      ),
    );

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<InsufficientStockFailure>()),
      (_) => fail('Expected InsufficientStockFailure'),
    );

    // Item A must NOT be deducted because the transaction rolled back
    final checkA = await productDataSource.getProductById(itemA.id!);
    expect(checkA.stockQuantity, 10);

    final db = await dbService.database;
    final sales = await db.query(DatabaseTables.sales);
    expect(sales, isEmpty);
  });
}
