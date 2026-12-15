import 'package:atlasims/core/utils/app_constants.dart';
import 'dart:io';

import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await dbService.init();
  });

  tearDown(() async {
    await dbService.close();
  });

  test('creates all 6 required tables and seeds categories & settings', () async {
    final db = await dbService.database;
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    final names = tables.map((r) => r['name'] as String).toSet();

    expect(
      names,
      containsAll({
        DatabaseTables.categories,
        DatabaseTables.products,
        DatabaseTables.sales,
        DatabaseTables.saleItems,
        DatabaseTables.stockMovements,
        DatabaseTables.settings,
      }),
    );

    final categories = await db.query(DatabaseTables.categories);
    expect(categories.length, greaterThanOrEqualTo(5));

    final settings = await db.query(DatabaseTables.settings);
    expect(settings.length, 1);
    expect(settings.first['store_name'], 'ATLAS STORE');
  });

  test('enforces unique non-empty barcode and non-negative constraints', () async {
    final db = await dbService.database;
    final now = DateTime.now().toIso8601String();

    await db.insert(DatabaseTables.products, {
      'name': 'Coke 500ml',
      'barcode': '8901234567890',
      'purchase_price_minor': 8000,
      'selling_price_minor': 10000,
      'stock_quantity': 10,
      'created_at': now,
      'updated_at': now,
    });

    // Duplicate non-empty barcode must fail.
    expect(
      () => db.insert(DatabaseTables.products, {
        'name': 'Duplicate Coke',
        'barcode': '8901234567890',
        'purchase_price_minor': 8000,
        'selling_price_minor': 10000,
        'stock_quantity': 5,
        'created_at': now,
        'updated_at': now,
      }),
      throwsException,
    );

    // Multiple products with NULL barcode must succeed.
    await db.insert(DatabaseTables.products, {
      'name': 'Loose Sugar',
      'barcode': null,
      'purchase_price_minor': 7000,
      'selling_price_minor': 9000,
      'stock_quantity': 20,
      'created_at': now,
      'updated_at': now,
    });
    await db.insert(DatabaseTables.products, {
      'name': 'Loose Rice',
      'barcode': null,
      'purchase_price_minor': 12000,
      'selling_price_minor': 15000,
      'stock_quantity': 15,
      'created_at': now,
      'updated_at': now,
    });

    // Negative price must fail CHECK constraint.
    expect(
      () => db.insert(DatabaseTables.products, {
        'name': 'Invalid Price',
        'purchase_price_minor': 100,
        'selling_price_minor': -200,
        'stock_quantity': 1,
        'created_at': now,
        'updated_at': now,
      }),
      throwsException,
    );

    // Negative stock is allowed from schema v2 (recorded overselling).
    await db.insert(DatabaseTables.products, {
      'name': 'Oversold Item',
      'purchase_price_minor': 100,
      'selling_price_minor': 200,
      'stock_quantity': -2,
      'created_at': now,
      'updated_at': now,
    });
  });

  test('foreign keys are enforced after open', () async {
    final db = await dbService.database;
    final fk = await db.rawQuery('PRAGMA foreign_keys');
    expect(fk.first.values.first, 1);
  });

  test('upgrading a v1 database to v2 keeps all data and links', () async {
    await dbService.close();
    final dir = await Directory.systemTemp.createTemp('atlasims_migration');
    final path = '${dir.path}/upgrade.db';
    final now = DateTime.now().toIso8601String();

    final v1 = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: path,
      version: 1,
    );
    final db1 = await v1.database;
    final productId = await db1.insert(DatabaseTables.products, {
      'name': 'Coke 500ml',
      'barcode': '8901234567890',
      'sku': 'COK-500',
      'category_id': 2,
      'purchase_price_minor': 8000,
      'selling_price_minor': 10000,
      'stock_quantity': 4,
      'created_at': now,
      'updated_at': now,
    });
    await db1.insert(DatabaseTables.stockMovements, {
      'product_id': productId,
      'previous_quantity': 0,
      'new_quantity': 4,
      'quantity_changed': 4,
      'transaction_type': 'INITIAL_STOCK',
      'reason': 'seed',
      'created_at': now,
    });
    final saleId = await db1.insert(DatabaseTables.sales, {
      'invoice_number': 'INV-1',
      'subtotal_minor': 10000,
      'grand_total_minor': 10000,
      'total_items': 1,
      'created_at': now,
    });
    await db1.insert(DatabaseTables.saleItems, {
      'sale_id': saleId,
      'product_id': productId,
      'product_name': 'Coke 500ml',
      'unit_price_minor': 10000,
      'quantity': 1,
      'line_total_minor': 10000,
    });
    // v1 rejects negative stock.
    await expectLater(
      db1.update(DatabaseTables.products, {'stock_quantity': -1}),
      throwsException,
    );
    await v1.close();

    final v2 = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: path,
    );
    final db2 = await v2.database;
    expect(await db2.getVersion(), AppConstants.databaseVersion);

    final products = await db2.query(DatabaseTables.products);
    expect(products.single['id'], productId);
    expect(products.single['barcode'], '8901234567890');
    expect(products.single['category_id'], 2);
    expect(products.single['stock_quantity'], 4);
    expect((await db2.query(DatabaseTables.stockMovements)).length, 1);
    final items = await db2.query(DatabaseTables.saleItems);
    expect(items.single['product_id'], productId);

    // Negative stock now allowed; uniqueness and links still enforced.
    await db2.update(DatabaseTables.products, {'stock_quantity': -1});
    await expectLater(
      db2.insert(DatabaseTables.products, {
        'name': 'Dup',
        'barcode': '8901234567890',
        'created_at': now,
        'updated_at': now,
      }),
      throwsException,
    );
    await expectLater(
      db2.insert(DatabaseTables.stockMovements, {
        'product_id': 9999,
        'previous_quantity': 0,
        'new_quantity': 1,
        'quantity_changed': 1,
        'transaction_type': 'X',
        'reason': 'orphan',
        'created_at': now,
      }),
      throwsException,
    );
    expect(await db2.rawQuery('PRAGMA foreign_key_check'), isEmpty);

    await v2.close();
    await dir.delete(recursive: true);
  });
}
