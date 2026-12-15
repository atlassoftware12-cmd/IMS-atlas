import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/purchases/purchases_service.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';

/// Fills an empty shop with realistic products and a week of sales, for
/// showing AtlasIMS to a client, and removes exactly that data again.
class SampleDataService {
  SampleDataService(this._db, this._prefs, this._products, this._pos);

  final DatabaseService _db;
  final PreferencesService _prefs;
  final ProductLocalDataSource _products;
  final PosLocalDataSource _pos;

  static const _skuPrefix = 'DEMO-';
  static const _note = 'Sample data';

  bool get isLoaded => _prefs.getSampleDataLoaded();

  /// Sample data only goes into a shop with no products and no sales.
  Future<bool> canLoad() async {
    final db = await _db.database;
    int count(List<Map<String, Object?>> r) => (r.first['n'] as num).toInt();
    final products = count(
      await db.rawQuery('SELECT COUNT(*) AS n FROM ${DatabaseTables.products}'),
    );
    final sales = count(
      await db.rawQuery('SELECT COUNT(*) AS n FROM ${DatabaseTables.sales}'),
    );
    return products == 0 && sales == 0;
  }

  static const _items = [
    ('Coca-Cola 500ml', 'Beverages', 6000, 8000, 48, '8901764012273'),
    ('Wai Wai Noodles', 'Snacks & Bakery', 1800, 2500, 120, '8901725181222'),
    ('Dabur Real Mango 1L', 'Beverages', 18000, 22000, 4, '8901207017308'),
    ('Sunsilk Shampoo 180ml', 'Personal Care', 26000, 32000, 12, '8901030733291'),
    ('DDC Milk 500ml', 'Dairy & Frozen', 4500, 5500, 0, '2001234567893'),
    ('Basmati Rice 5kg', 'Groceries', 95000, 115000, 18, '2009876543217'),
    ('Surf Excel 1kg', 'Household', 21000, 26500, 3, '8901030865237'),
    ('Britannia Good Day', 'Snacks & Bakery', 4000, 5000, 64, '8901063151918'),
    ('Tokla Tea 500g', 'Groceries', 28000, 34000, 22, '8908001358018'),
    ('Real Juice Apple 1L', 'Beverages', 19000, 23500, 9, '8908001358025'),
  ];

  static const _baskets = [
    [(0, 2), (1, 5)], [(5, 1)], [(3, 1), (7, 3)], [(8, 2), (1, 10)],
    [(0, 6)], [(9, 1), (7, 2), (1, 4)], [(5, 2), (8, 1)], [(0, 3), (2, 1)],
    [(1, 8)], [(3, 2)], [(7, 4), (0, 2)], [(6, 1), (1, 3)],
    [(8, 1), (7, 2)], [(0, 4), (9, 1)],
  ];

  Future<void> load() async {
    if (!await canLoad()) {
      throw StateError(
        'Sample data can only be added to an empty shop.',
      );
    }
    final db = await _db.database;
    final categories = {
      for (final r in await db.query(DatabaseTables.categories))
        (r['name'] as String).toLowerCase(): r['id'] as int,
    };
    final now = DateTime.now().toIso8601String();
    final created = <ProductModel>[];
    for (final (name, cat, cost, price, stock, code) in _items) {
      created.add(await _products.createProduct(ProductModel(
        name: name,
        sku: '$_skuPrefix${created.length + 101}',
        barcode: code,
        categoryId: categories[cat.toLowerCase()],
        purchasePriceMinor: cost,
        sellingPriceMinor: price,
        // Extra stock now, so the sales below leave the listed amount.
        stockQuantity: stock + 40,
        minStockLevel: 5,
        createdAt: now,
        updatedAt: now,
      )));
    }

    for (var i = 0; i < _baskets.length; i++) {
      final cart = [
        for (final (idx, qty) in _baskets[i])
          CartItemModel(product: created[idx], quantity: qty),
      ];
      final total = cart.fold<int>(0, (s, c) => s + c.lineTotalMinor);
      final method = switch (i % 5) {
        1 => PaymentMethod.qr,
        3 => PaymentMethod.card,
        _ => PaymentMethod.cash,
      };
      final sale = await _pos.checkout(CheckoutRequest(
        items: cart,
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: method == PaymentMethod.cash
            ? (total / 50000).ceil() * 50000
            : total,
        paymentMethod: method,
        allowNegativeStock: true,
        customerName: i % 4 == 0 ? 'Sita Gurung' : null,
        notes: _note,
      ));
      final when = DateTime.now().subtract(
        Duration(days: i % 7, hours: (i * 3) % 9),
      );
      await db.update(
        DatabaseTables.sales,
        {'created_at': when.toIso8601String()},
        where: 'id = ?',
        whereArgs: [sale.id],
      );
    }

    // Udharo: two customers with credit bills, one part paid back.
    final customers = CustomersService(_db);
    final sita = await customers.save(const PartyModel(
      name: 'Sita Gurung',
      phone: '9800000001',
      notes: _note,
    ));
    final ram = await customers.save(const PartyModel(
      name: 'Ram Thapa',
      phone: '9800000002',
      notes: _note,
    ));
    final sampleSales = await db.query(
      DatabaseTables.sales,
      columns: ['id'],
      where: 'notes = ?',
      whereArgs: [_note],
      orderBy: 'id ASC',
    );
    for (final (i, row) in sampleSales.indexed) {
      if (i % 4 != 0) continue;
      await db.update(
        DatabaseTables.sales,
        {
          'payment_method': 'credit',
          'paid_minor': 0,
          'change_minor': 0,
          'customer_id': i % 8 == 0 ? sita.id : ram.id,
          'customer_name': i % 8 == 0 ? sita.name : ram.name,
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    await customers.recordPayment(
      customerId: sita.id!,
      amountMinor: 20000,
      note: _note,
    );

    // A supplier delivery, half paid.
    final purchases = PurchasesService(_db);
    final supplier = await purchases.saveSupplier(const PartyModel(
      name: 'Himal Traders',
      phone: '9800000003',
      notes: _note,
    ));
    await purchases.createPurchase(
      supplier: supplier,
      billNumber: 'HT-1042',
      lines: [
        (product: created[0], quantity: 24, unitCostMinor: 6000),
        (product: created[1], quantity: 60, unitCostMinor: 1800),
      ],
      paidMinor: 100000,
      notes: _note,
      at: DateTime.now().subtract(const Duration(days: 3)),
    );

    // Put stock back to the listed numbers (some low, one out).
    for (var i = 0; i < created.length; i++) {
      await db.update(
        DatabaseTables.products,
        {'stock_quantity': _items[i].$5},
        where: 'id = ?',
        whereArgs: [created[i].id],
      );
    }
    await _prefs.setSampleDataLoaded(true);
  }

  /// Deletes the sample products and sales, leaving anything real.
  Future<void> remove() async {
    await _db.runInTransaction((txn) async {
      await txn.delete(
        DatabaseTables.sales,
        where: 'notes = ?',
        whereArgs: [_note],
      );
      await txn.delete(
        DatabaseTables.products,
        where: 'sku LIKE ?',
        whereArgs: ['$_skuPrefix%'],
      );
      for (final t in [
        DatabaseTables.purchases,
        DatabaseTables.customers,
        DatabaseTables.suppliers,
      ]) {
        await txn.delete(t, where: 'notes = ?', whereArgs: [_note]);
      }
    });
    await _prefs.setSampleDataLoaded(false);
  }
}
