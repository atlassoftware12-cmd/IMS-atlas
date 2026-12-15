import 'dart:typed_data';

import 'package:atlasims/core/backup/backup_service.dart';
import 'package:atlasims/core/demo/sample_data_service.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/reports/daily_report.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService db;
  late ProductLocalDataSource products;
  late PosLocalDataSource pos;
  late ReturnsService returns;
  late PreferencesService prefs;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesService(await SharedPreferences.getInstance());
    db = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await db.init();
    products = ProductLocalDataSourceImpl(db);
    pos = PosLocalDataSourceImpl(db);
    returns = ReturnsService(db);
  });

  tearDown(() => db.close());

  Future<ProductModel> product(String name, int price, int stock) {
    final now = DateTime.now().toIso8601String();
    return products.createProduct(ProductModel(
      name: name,
      sellingPriceMinor: price,
      stockQuantity: stock,
      minStockLevel: 1,
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<int> stockOf(int id) async {
    final rows = await (await db.database).query(
      DatabaseTables.products,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.single['stock_quantity']! as int;
  }

  Future<SaleModel> sell(
    List<CartItemModel> items, {
    int discount = 0,
    int taxBps = 0,
    PaymentMethod method = PaymentMethod.cash,
  }) {
    return pos.checkout(CheckoutRequest(
      items: items,
      discountMinor: discount,
      taxRateBps: taxBps,
      paidMinor: 10000000,
      paymentMethod: method,
      allowNegativeStock: false,
    ));
  }

  test('refund restocks, pays back the share of discount and tax, '
      'and cannot return more than was sold', () async {
    final milk = await product('Milk', 10000, 10);
    final tea = await product('Tea', 5000, 10);
    // Subtotal 25000, discount 5000 -> 20000, 13% tax -> 22600 total.
    final sale = await sell(
      [
        CartItemModel(product: milk, quantity: 2),
        CartItemModel(product: tea, quantity: 1),
      ],
      discount: 5000,
      taxBps: 1300,
    );
    expect(sale.grandTotalMinor, 22600);
    expect(await stockOf(milk.id!), 8);

    final milkLine = sale.items.firstWhere((i) => i.productName == 'Milk');
    final r = await returns.createReturn(
      sale: sale,
      lines: [(item: milkLine, quantity: 1)],
      kind: ReturnKind.refund,
      refundMethod: PaymentMethod.cash,
      reason: 'damaged box',
    );
    // 10000 of 25000 subtotal -> 40% of 22600.
    expect(r.amountMinor, 9040);
    expect(await stockOf(milk.id!), 9);
    expect(await returns.returnedQuantities(sale.id!), {milkLine.id: 1});

    await expectLater(
      returns.createReturn(
        sale: sale,
        lines: [(item: milkLine, quantity: 2)],
        kind: ReturnKind.refund,
      ),
      throwsA(anything),
    );
  });

  test('exchange gives pre-tax credit; restock can be turned off', () async {
    final rice = await product('Rice', 100000, 5);
    final sale = await sell(
      [CartItemModel(product: rice, quantity: 1)],
      taxBps: 1300,
    );
    final r = await returns.createReturn(
      sale: sale,
      lines: [(item: sale.items.single, quantity: 1)],
      kind: ReturnKind.exchange,
      restock: false,
    );
    expect(r.amountMinor, 100000);
    expect(r.refundMethod, isNull);
    expect(await stockOf(rice.id!), 4);
  });

  test('day closing totals sales, refunds and cash expected', () async {
    final a = await product('A', 10000, 50);
    final cash = await sell([CartItemModel(product: a, quantity: 3)]);
    await sell(
      [CartItemModel(product: a, quantity: 1)],
      method: PaymentMethod.qr,
    );
    await returns.createReturn(
      sale: cash,
      lines: [(item: cash.items.single, quantity: 1)],
      kind: ReturnKind.refund,
      refundMethod: PaymentMethod.cash,
    );

    final report = await DailyReportService(db, returns).build(DateTime.now());
    expect(report.salesCount, 2);
    expect(report.grossMinor, 40000);
    expect(report.refundsMinor, 10000);
    expect(report.netMinor, 30000);
    expect(report.cashExpectedMinor, 20000);
    expect(report.netFor(PaymentMethod.qr), 10000);

    final pdf = await DailyReportService(db, returns).pdf(
      report,
      storeName: 'Test',
      currencySymbol: 'Rs.',
      openingCashMinor: 5000,
      countedCashMinor: 25000,
    );
    expect(pdf.length, greaterThan(500));
  });

  test('backup round-trips every table and rejects other files', () async {
    final a = await product('A', 10000, 50);
    final sale = await sell([CartItemModel(product: a, quantity: 2)]);
    await returns.createReturn(
      sale: sale,
      lines: [(item: sale.items.single, quantity: 1)],
      kind: ReturnKind.refund,
    );
    final backup = BackupService(db, prefs);
    final bytes = await backup.export();
    final summary = backup.inspect(bytes);
    expect(summary.products, 1);
    expect(summary.sales, 1);

    // Change the data, then restore.
    await product('B', 500, 1);
    await backup.restore(bytes);
    final conn = await db.database;
    expect((await conn.query(DatabaseTables.products)).length, 1);
    expect((await conn.query(DatabaseTables.saleReturns)).length, 1);
    expect(await stockOf(a.id!), 49);

    expect(
      () => backup.inspect(Uint8List.fromList('{"x":1}'.codeUnits)),
      throwsA(isA<BackupException>()),
    );
  });

  test('sample shop loads into an empty shop and removes cleanly', () async {
    final sample = SampleDataService(db, prefs, products, pos);
    expect(await sample.canLoad(), isTrue);
    await sample.load();
    expect(sample.isLoaded, isTrue);
    final conn = await db.database;
    expect((await conn.query(DatabaseTables.products)).length, 10);
    expect((await conn.query(DatabaseTables.sales)).length, greaterThan(10));
    expect(await sample.canLoad(), isFalse);

    await product('Real item', 100, 1);
    await sample.remove();
    expect((await conn.query(DatabaseTables.products)).length, 1);
    expect((await conn.query(DatabaseTables.sales)), isEmpty);
  });
}
