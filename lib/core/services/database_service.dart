import 'package:atlasims/core/services/database_factory_init.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Manages SQLite initialization, normalized schema creation, indexes,
/// default seed data, and versioned schema migrations for AtlasIMS.
class DatabaseService {
  DatabaseService({
    this._databaseFactory,
    this._databasePathOverride,
    int? version,
  }) : _version = version ?? AppConstants.databaseVersion;

  final DatabaseFactory? _databaseFactory;
  final String? _databasePathOverride;

  /// Schema version to open. Only tests pass a value, to build an older
  /// schema and then exercise the migrations on it.
  final int _version;
  Database? _database;

  /// Returns an open [Database] instance, initializing it lazily if needed.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  /// Explicitly initializes the database connection (called during app startup).
  Future<void> init() async {
    await database;
  }

  /// Runs [action] inside an atomic SQLite transaction.
  Future<T> runInTransaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }

  Future<Database> _openDatabase() async {
    final factory = _databaseFactory ?? resolvePlatformDatabaseFactory();
    final path = _databasePathOverride ??
        (kIsWeb
            ? AppConstants.databaseName
            : p.join(
                await resolveDatabaseDirectory(factory),
                AppConstants.databaseName,
              ));

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: _onOpen,
      ),
    );
  }

  /// Foreign keys are switched on only after create/upgrade has finished.
  /// Migrations that rebuild a table (SQLite cannot alter a CHECK constraint)
  /// must run with foreign keys off, or dropping the old table would cascade
  /// into child rows. The PRAGMA cannot be changed inside the transaction
  /// sqflite wraps create/upgrade in, so it is left off until here.
  Future<void> _onOpen(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Builds the version 1 schema, then applies every migration up to
  /// [version], so fresh installs and upgrades end at the same schema.
  Future<void> _onCreate(Database db, int version) async {
    await _createSchemaV1(db);
    await _onUpgrade(db, 1, version);
  }

  Future<void> _createSchemaV1(Database db) async {
    final batch = db.batch();

    // 1. Categories
    batch.execute('''
      CREATE TABLE ${DatabaseTables.categories} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL COLLATE NOCASE,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE UNIQUE INDEX idx_categories_name
      ON ${DatabaseTables.categories}(name)
    ''');

    // 2. Products (monetary values stored in integer minor units)
    batch.execute('''
      CREATE TABLE ${DatabaseTables.products} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT,
        barcode TEXT,
        barcode_format TEXT,
        category_id INTEGER REFERENCES ${DatabaseTables.categories}(id) ON DELETE SET NULL,
        brand TEXT,
        purchase_price_minor INTEGER NOT NULL DEFAULT 0 CHECK (purchase_price_minor >= 0),
        selling_price_minor INTEGER NOT NULL DEFAULT 0 CHECK (selling_price_minor >= 0),
        stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
        min_stock_level INTEGER NOT NULL DEFAULT 5 CHECK (min_stock_level >= 0),
        unit TEXT NOT NULL DEFAULT 'pcs',
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE UNIQUE INDEX idx_products_barcode
      ON ${DatabaseTables.products}(barcode)
      WHERE barcode IS NOT NULL AND barcode != ''
    ''');
    batch.execute('''
      CREATE UNIQUE INDEX idx_products_sku
      ON ${DatabaseTables.products}(sku)
      WHERE sku IS NOT NULL AND sku != ''
    ''');
    batch.execute('''
      CREATE INDEX idx_products_name
      ON ${DatabaseTables.products}(name)
    ''');
    batch.execute('''
      CREATE INDEX idx_products_category_id
      ON ${DatabaseTables.products}(category_id)
    ''');

    // 3. Sales (invoices)
    batch.execute('''
      CREATE TABLE ${DatabaseTables.sales} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        subtotal_minor INTEGER NOT NULL CHECK (subtotal_minor >= 0),
        discount_minor INTEGER NOT NULL DEFAULT 0 CHECK (discount_minor >= 0),
        tax_rate_bps INTEGER NOT NULL DEFAULT 0 CHECK (tax_rate_bps >= 0),
        tax_minor INTEGER NOT NULL DEFAULT 0 CHECK (tax_minor >= 0),
        grand_total_minor INTEGER NOT NULL CHECK (grand_total_minor >= 0),
        paid_minor INTEGER NOT NULL DEFAULT 0 CHECK (paid_minor >= 0),
        change_minor INTEGER NOT NULL DEFAULT 0 CHECK (change_minor >= 0),
        payment_method TEXT NOT NULL DEFAULT 'cash',
        total_items INTEGER NOT NULL CHECK (total_items > 0),
        customer_name TEXT,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE INDEX idx_sales_created_at
      ON ${DatabaseTables.sales}(created_at DESC)
    ''');

    // 4. Sale Items (preserves historical product name and unit price)
    batch.execute('''
      CREATE TABLE ${DatabaseTables.saleItems} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL REFERENCES ${DatabaseTables.sales}(id) ON DELETE CASCADE,
        product_id INTEGER REFERENCES ${DatabaseTables.products}(id) ON DELETE SET NULL,
        product_name TEXT NOT NULL,
        sku TEXT,
        barcode TEXT,
        unit_price_minor INTEGER NOT NULL CHECK (unit_price_minor >= 0),
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        line_total_minor INTEGER NOT NULL CHECK (line_total_minor >= 0)
      )
    ''');
    batch.execute('''
      CREATE INDEX idx_sale_items_sale_id
      ON ${DatabaseTables.saleItems}(sale_id)
    ''');
    batch.execute('''
      CREATE INDEX idx_sale_items_product_id
      ON ${DatabaseTables.saleItems}(product_id)
    ''');

    // 5. Stock Movements (full inventory audit trail)
    batch.execute('''
      CREATE TABLE ${DatabaseTables.stockMovements} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES ${DatabaseTables.products}(id) ON DELETE CASCADE,
        previous_quantity INTEGER NOT NULL CHECK (previous_quantity >= 0),
        new_quantity INTEGER NOT NULL CHECK (new_quantity >= 0),
        quantity_changed INTEGER NOT NULL,
        transaction_type TEXT NOT NULL,
        reason TEXT NOT NULL,
        reference_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE INDEX idx_stock_movements_product_id
      ON ${DatabaseTables.stockMovements}(product_id, created_at DESC)
    ''');

    // 6. Settings (single-row configuration table)
    batch.execute('''
      CREATE TABLE ${DatabaseTables.settings} (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        store_name TEXT NOT NULL,
        store_address TEXT,
        store_phone TEXT,
        currency_symbol TEXT NOT NULL DEFAULT 'Rs.',
        default_tax_rate_bps INTEGER NOT NULL DEFAULT 0 CHECK (default_tax_rate_bps >= 0),
        allow_negative_stock INTEGER NOT NULL DEFAULT 0,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        ean13_prefix TEXT NOT NULL DEFAULT '200',
        updated_at TEXT NOT NULL
      )
    ''');

    final now = DateTime.now().toIso8601String();

    // Seed initial default categories for immediate usability.
    const defaultCategories = [
      'General',
      'Beverages',
      'Snacks & Bakery',
      'Groceries',
      'Dairy & Frozen',
      'Household',
      'Personal Care',
    ];
    for (final category in defaultCategories) {
      batch.insert(DatabaseTables.categories, {
        'name': category,
        'description': '$category items',
        'created_at': now,
        'updated_at': now,
      });
    }

    // Seed singleton settings row.
    batch.insert(DatabaseTables.settings, {
      'id': 1,
      'store_name': AppConstants.defaultStoreName,
      'currency_symbol': AppConstants.defaultCurrencySymbol,
      'default_tax_rate_bps': AppConstants.defaultTaxRateBps,
      'allow_negative_stock': 0,
      'theme_mode': 'system',
      'ean13_prefix': '200',
      'updated_at': now,
    });

    await batch.commit(noResult: true);
  }

  /// Versioned migration runner. sqflite already runs this inside a
  /// transaction, so a failed migration rolls back the whole upgrade.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      final migration = _migrations[version];
      if (migration != null) {
        await migration(db);
      }
    }
    if (newVersion > oldVersion) {
      final violations = await db.rawQuery('PRAGMA foreign_key_check');
      if (violations.isNotEmpty) {
        throw StateError(
          'Schema migration left ${violations.length} foreign key violations.',
        );
      }
    }
  }

  static final Map<int, Future<void> Function(DatabaseExecutor db)>
      _migrations = {
    2: _migrateV2AllowNegativeStock,
    3: _migrateV3Returns,
    4: _migrateV4CustomersSuppliers,
  };

  /// v4: customers with a credit (udharo) ledger, suppliers and purchases.
  static Future<void> _migrateV4CustomersSuppliers(DatabaseExecutor db) async {
    for (final t in [DatabaseTables.customers, DatabaseTables.suppliers]) {
      await db.execute('''
        CREATE TABLE $t (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          phone TEXT,
          address TEXT,
          notes TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_${t}_name ON $t(name COLLATE NOCASE)');
    }
    await db.execute(
      'ALTER TABLE ${DatabaseTables.sales} ADD COLUMN customer_id INTEGER '
      'REFERENCES ${DatabaseTables.customers}(id) ON DELETE SET NULL',
    );
    await db.execute(
      'CREATE INDEX idx_sales_customer_id ON ${DatabaseTables.sales}(customer_id)',
    );
    await db.execute('''
      CREATE TABLE ${DatabaseTables.customerPayments} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES ${DatabaseTables.customers}(id) ON DELETE CASCADE,
        amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
        method TEXT NOT NULL DEFAULT 'cash',
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_customer_payments_customer '
      'ON ${DatabaseTables.customerPayments}(customer_id, created_at)',
    );
    await db.execute('''
      CREATE TABLE ${DatabaseTables.purchases} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER REFERENCES ${DatabaseTables.suppliers}(id) ON DELETE SET NULL,
        supplier_name TEXT,
        bill_number TEXT,
        total_minor INTEGER NOT NULL CHECK (total_minor >= 0),
        paid_minor INTEGER NOT NULL DEFAULT 0 CHECK (paid_minor >= 0),
        total_items INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_purchases_created_at '
      'ON ${DatabaseTables.purchases}(created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_purchases_supplier '
      'ON ${DatabaseTables.purchases}(supplier_id)',
    );
    await db.execute('''
      CREATE TABLE ${DatabaseTables.purchaseItems} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL REFERENCES ${DatabaseTables.purchases}(id) ON DELETE CASCADE,
        product_id INTEGER REFERENCES ${DatabaseTables.products}(id) ON DELETE SET NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        unit_cost_minor INTEGER NOT NULL CHECK (unit_cost_minor >= 0),
        line_total_minor INTEGER NOT NULL CHECK (line_total_minor >= 0)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_purchase_items_purchase '
      'ON ${DatabaseTables.purchaseItems}(purchase_id)',
    );
    await db.execute('''
      CREATE TABLE ${DatabaseTables.supplierPayments} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL REFERENCES ${DatabaseTables.suppliers}(id) ON DELETE CASCADE,
        amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
        method TEXT NOT NULL DEFAULT 'cash',
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  /// v3: returns, refunds and exchanges against a sale.
  static Future<void> _migrateV3Returns(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE ${DatabaseTables.saleReturns} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL REFERENCES ${DatabaseTables.sales}(id) ON DELETE CASCADE,
        return_number TEXT NOT NULL UNIQUE,
        kind TEXT NOT NULL DEFAULT 'refund',
        amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
        refund_method TEXT,
        restocked INTEGER NOT NULL DEFAULT 1,
        reason TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_sale_returns_sale_id '
      'ON ${DatabaseTables.saleReturns}(sale_id)',
    );
    await db.execute(
      'CREATE INDEX idx_sale_returns_created_at '
      'ON ${DatabaseTables.saleReturns}(created_at)',
    );
    await db.execute('''
      CREATE TABLE ${DatabaseTables.saleReturnItems} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        return_id INTEGER NOT NULL REFERENCES ${DatabaseTables.saleReturns}(id) ON DELETE CASCADE,
        sale_item_id INTEGER REFERENCES ${DatabaseTables.saleItems}(id) ON DELETE SET NULL,
        product_id INTEGER REFERENCES ${DatabaseTables.products}(id) ON DELETE SET NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_sale_return_items_return_id '
      'ON ${DatabaseTables.saleReturnItems}(return_id)',
    );
  }

  /// v2: drops the `>= 0` CHECKs on stock columns so that "allow negative
  /// stock" overselling is recorded truthfully instead of being clamped to 0.
  /// SQLite cannot alter a CHECK, so both tables are rebuilt and copied.
  static Future<void> _migrateV2AllowNegativeStock(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE products_v2 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT,
        barcode TEXT,
        barcode_format TEXT,
        category_id INTEGER REFERENCES ${DatabaseTables.categories}(id) ON DELETE SET NULL,
        brand TEXT,
        purchase_price_minor INTEGER NOT NULL DEFAULT 0 CHECK (purchase_price_minor >= 0),
        selling_price_minor INTEGER NOT NULL DEFAULT 0 CHECK (selling_price_minor >= 0),
        stock_quantity INTEGER NOT NULL DEFAULT 0,
        min_stock_level INTEGER NOT NULL DEFAULT 5 CHECK (min_stock_level >= 0),
        unit TEXT NOT NULL DEFAULT 'pcs',
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    const productColumns = 'id, name, sku, barcode, barcode_format, '
        'category_id, brand, purchase_price_minor, selling_price_minor, '
        'stock_quantity, min_stock_level, unit, description, is_active, '
        'created_at, updated_at';
    await db.execute(
      'INSERT INTO products_v2 ($productColumns) '
      'SELECT $productColumns FROM ${DatabaseTables.products}',
    );
    await db.execute('DROP TABLE ${DatabaseTables.products}');
    await db.execute(
      'ALTER TABLE products_v2 RENAME TO ${DatabaseTables.products}',
    );
    await db.execute('''
      CREATE UNIQUE INDEX idx_products_barcode
      ON ${DatabaseTables.products}(barcode)
      WHERE barcode IS NOT NULL AND barcode != ''
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_products_sku
      ON ${DatabaseTables.products}(sku)
      WHERE sku IS NOT NULL AND sku != ''
    ''');
    await db.execute(
      'CREATE INDEX idx_products_name ON ${DatabaseTables.products}(name)',
    );
    await db.execute(
      'CREATE INDEX idx_products_category_id '
      'ON ${DatabaseTables.products}(category_id)',
    );

    await db.execute('''
      CREATE TABLE stock_movements_v2 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES ${DatabaseTables.products}(id) ON DELETE CASCADE,
        previous_quantity INTEGER NOT NULL,
        new_quantity INTEGER NOT NULL,
        quantity_changed INTEGER NOT NULL,
        transaction_type TEXT NOT NULL,
        reason TEXT NOT NULL,
        reference_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    const movementColumns = 'id, product_id, previous_quantity, new_quantity, '
        'quantity_changed, transaction_type, reason, reference_id, created_at';
    await db.execute(
      'INSERT INTO stock_movements_v2 ($movementColumns) '
      'SELECT $movementColumns FROM ${DatabaseTables.stockMovements}',
    );
    await db.execute('DROP TABLE ${DatabaseTables.stockMovements}');
    await db.execute(
      'ALTER TABLE stock_movements_v2 RENAME TO ${DatabaseTables.stockMovements}',
    );
    await db.execute('''
      CREATE INDEX idx_stock_movements_product_id
      ON ${DatabaseTables.stockMovements}(product_id, created_at DESC)
    ''');
  }
}
