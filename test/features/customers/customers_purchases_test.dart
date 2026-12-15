import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/purchases/purchases_service.dart';
import 'package:atlasims/features/reports/daily_report.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService db;
  late ProductLocalDataSource products;
  late PosLocalDataSource pos;
  late CustomersService customers;
  late PurchasesService purchases;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await db.init();
    products = ProductLocalDataSourceImpl(db);
    pos = PosLocalDataSourceImpl(db);
    customers = CustomersService(db);
    purchases = PurchasesService(db);
  });

  tearDown(() => db.close());

  Future<ProductModel> product(String name, int price, int stock,
      {int cost = 0}) {
    final now = DateTime.now().toIso8601String();
    return products.createProduct(ProductModel(
      name: name,
      sellingPriceMinor: price,
      purchasePriceMinor: cost,
      stockQuantity: stock,
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<ProductModel> fresh(int id) => products.getProductById(id);

  test('credit sale needs a customer and builds their udharo balance',
      () async {
    final rice = await product('Rice', 100000, 10);

    await expectLater(
      pos.checkout(CheckoutRequest(
        items: [CartItemModel(product: rice, quantity: 1)],
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 0,
        paymentMethod: PaymentMethod.credit,
        allowNegativeStock: false,
      )),
      throwsA(isA<ValidationException>()),
    );

    final sita = await customers.save(const PartyModel(name: 'Sita'));
    // Rs 2,000 bill, Rs 500 paid now -> owes 1,500.
    final sale = await pos.checkout(CheckoutRequest(
      items: [CartItemModel(product: rice, quantity: 2)],
      discountMinor: 0,
      taxRateBps: 0,
      paidMinor: 50000,
      paymentMethod: PaymentMethod.credit,
      allowNegativeStock: false,
      customerId: sita.id,
      customerName: sita.name,
    ));
    expect((await customers.get(sita.id!)).balanceMinor, 150000);

    // A cash sale to the same customer does not change the balance.
    await pos.checkout(CheckoutRequest(
      items: [CartItemModel(product: rice, quantity: 1)],
      discountMinor: 0,
      taxRateBps: 0,
      paidMinor: 100000,
      paymentMethod: PaymentMethod.cash,
      allowNegativeStock: false,
      customerId: sita.id,
    ));
    expect((await customers.get(sita.id!)).balanceMinor, 150000);

    // Returning one bag onto her account takes Rs 1,000 off.
    await ReturnsService(db).createReturn(
      sale: sale,
      lines: [(item: sale.items.single, quantity: 1)],
      kind: ReturnKind.refund,
      refundMethod: PaymentMethod.credit,
    );
    expect((await customers.get(sita.id!)).balanceMinor, 50000);

    await customers.recordPayment(
      customerId: sita.id!,
      amountMinor: 30000,
      method: PaymentMethod.qr,
    );
    final st = await customers.statement(sita.id!);
    expect(st.balanceMinor, 20000);
    expect(st.entries.length, 4); // 2 bills, 1 return, 1 payment
    expect((await customers.list(owingOnly: true)).single.name, 'Sita');
    expect(await customers.totalOwed(), 20000);

    final report = await DailyReportService(db, ReturnsService(db))
        .build(DateTime.now());
    expect(report.collectionsByMethod[PaymentMethod.qr], 30000);
    // Cash: only the cash bill; credit refund is not cash out.
    expect(report.cashExpectedMinor, 100000);
  });

  test('purchase adds stock, updates cost and tracks supplier dues', () async {
    final tea = await product('Tea', 34000, 2, cost: 25000);
    final supplier =
        await purchases.saveSupplier(const PartyModel(name: 'Himal Traders'));

    final pu = await purchases.createPurchase(
      supplier: supplier,
      billNumber: 'HT-1',
      lines: [(product: tea, quantity: 10, unitCostMinor: 28000)],
      paidMinor: 100000,
    );
    expect(pu.totalMinor, 280000);
    expect(pu.dueMinor, 180000);

    final after = await fresh(tea.id!);
    expect(after.stockQuantity, 12);
    expect(after.purchasePriceMinor, 28000);

    expect((await purchases.supplier(supplier.id!)).balanceMinor, 180000);
    await purchases.paySupplier(supplierId: supplier.id!, amountMinor: 80000);
    expect((await purchases.supplier(supplier.id!)).balanceMinor, 100000);

    final moves = await (await db.database).query(
      DatabaseTables.stockMovements,
      where: "transaction_type = 'PURCHASE'",
    );
    expect(moves.single['quantity_changed'], 10);

    // Cost not updated when asked not to.
    await purchases.createPurchase(
      lines: [(product: after, quantity: 1, unitCostMinor: 1)],
      updateCost: false,
    );
    expect((await fresh(tea.id!)).purchasePriceMinor, 28000);

    await expectLater(
      purchases.createPurchase(
        lines: [(product: after, quantity: 1, unitCostMinor: 100)],
        paidMinor: 500,
      ),
      throwsA(isA<ValidationException>()),
    );
  });

  test('BS dates convert correctly', () {
    expect(NepaliDate.bs(DateTime(2026, 4, 14)), '2083-01-01 BS');
    expect(NepaliDate.bs(DateTime(2026, 12, 15)), '2083-08-29 BS');
    expect(NepaliDate.bsLong(DateTime(2026, 12, 15)), '29 Mangsir 2083');
  });
}
