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

    // Negative stock must fail CHECK constraint.
    expect(
      () => db.insert(DatabaseTables.products, {
        'name': 'Invalid Stock',
        'purchase_price_minor': 100,
        'selling_price_minor': 200,
        'stock_quantity': -1,
        'created_at': now,
        'updated_at': now,
      }),
      throwsException,
    );
  });
}
