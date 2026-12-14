import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:sqflite/sqflite.dart';

/// Local SQLite data source for products and categories.
abstract interface class ProductLocalDataSource {
  Future<List<ProductModel>> getProducts(ProductFilter filter);
  Future<ProductModel> getProductById(int id);
  Future<ProductModel> getProductByBarcode(String barcode);
  Future<ProductModel> createProduct(ProductModel product);
  Future<ProductModel> updateProduct(ProductModel product);
  Future<void> deleteProduct(int id);
  Future<List<CategoryModel>> getCategories();
  Future<CategoryModel> createCategory(String name, {String? description});
}

class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  const ProductLocalDataSourceImpl(this._databaseService);

  final DatabaseService _databaseService;

  static const String _selectWithCategory = '''
    SELECT p.*, c.name AS category_name
    FROM ${DatabaseTables.products} p
    LEFT JOIN ${DatabaseTables.categories} c ON p.category_id = c.id
  ''';

  @override
  Future<List<ProductModel>> getProducts(ProductFilter filter) async {
    try {
      final db = await _databaseService.database;
      final whereClauses = <String>['p.is_active = 1'];
      final whereArgs = <Object?>[];

      final query = filter.searchQuery.trim();
      if (query.isNotEmpty) {
        final likePattern = '%$query%';
        whereClauses.add(
          '(p.name LIKE ? OR p.sku LIKE ? OR p.barcode LIKE ? OR p.brand LIKE ?)',
        );
        whereArgs.addAll([likePattern, likePattern, likePattern, likePattern]);
      }

      if (filter.categoryId != null) {
        whereClauses.add('p.category_id = ?');
        whereArgs.add(filter.categoryId);
      }

      switch (filter.stockFilter) {
        case ProductStockFilter.all:
          break;
        case ProductStockFilter.inStock:
          whereClauses.add('p.stock_quantity > 0');
        case ProductStockFilter.lowStock:
          whereClauses.add(
            'p.stock_quantity > 0 AND p.stock_quantity <= p.min_stock_level',
          );
        case ProductStockFilter.outOfStock:
          whereClauses.add('p.stock_quantity <= 0');
      }

      final whereSql = 'WHERE ${whereClauses.join(' AND ')}';

      final orderBySql = switch (filter.sortBy) {
        ProductSortBy.nameAsc => 'ORDER BY p.name COLLATE NOCASE ASC',
        ProductSortBy.nameDesc => 'ORDER BY p.name COLLATE NOCASE DESC',
        ProductSortBy.priceAsc => 'ORDER BY p.selling_price_minor ASC',
        ProductSortBy.priceDesc => 'ORDER BY p.selling_price_minor DESC',
        ProductSortBy.stockAsc => 'ORDER BY p.stock_quantity ASC',
        ProductSortBy.stockDesc => 'ORDER BY p.stock_quantity DESC',
        ProductSortBy.newest => 'ORDER BY p.created_at DESC, p.id DESC',
      };

      final rows = await db.rawQuery(
        '$_selectWithCategory $whereSql $orderBySql',
        whereArgs,
      );
      return rows.map(ProductModel.fromMap).toList();
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to load products from database.',
        cause: error,
      );
    }
  }

  @override
  Future<ProductModel> getProductById(int id) async {
    try {
      final db = await _databaseService.database;
      final rows = await db.rawQuery(
        '$_selectWithCategory WHERE p.id = ? LIMIT 1',
        [id],
      );
      if (rows.isEmpty) {
        throw NotFoundException('Product #$id was not found.');
      }
      return ProductModel.fromMap(rows.first);
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to fetch product #$id.',
        cause: error,
      );
    }
  }

  @override
  Future<ProductModel> getProductByBarcode(String barcode) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) {
      throw const ValidationException('Barcode cannot be empty.');
    }
    try {
      final db = await _databaseService.database;
      final rows = await db.rawQuery(
        '$_selectWithCategory WHERE p.barcode = ? AND p.is_active = 1 LIMIT 1',
        [normalized],
      );
      if (rows.isEmpty) {
        throw NotFoundException('No product found for barcode "$normalized".');
      }
      return ProductModel.fromMap(rows.first);
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to look up barcode "$normalized".',
        cause: error,
      );
    }
  }

  @override
  Future<ProductModel> createProduct(ProductModel product) async {
    _validateProduct(product);
    if (product.stockQuantity < 0) {
      throw const ValidationException('Stock quantity cannot be negative.');
    }
    final now = DateTime.now().toIso8601String();
    final normalized = product.copyWith(
      name: product.name.trim(),
      sku: _normalizeNullable(product.sku),
      barcode: _normalizeNullable(product.barcode),
      brand: _normalizeNullable(product.brand),
      description: _normalizeNullable(product.description),
      createdAt: now,
      updatedAt: now,
    );

    try {
      final insertedId = await _databaseService.runInTransaction((txn) async {
        await _ensureUniqueBarcodeAndSku(
          txn,
          barcode: normalized.barcode,
          sku: normalized.sku,
        );

        final id = await txn.insert(
          DatabaseTables.products,
          normalized.toDbMap(),
        );

        if (normalized.stockQuantity > 0) {
          await txn.insert(DatabaseTables.stockMovements, {
            'product_id': id,
            'previous_quantity': 0,
            'new_quantity': normalized.stockQuantity,
            'quantity_changed': normalized.stockQuantity,
            'transaction_type': 'INITIAL_STOCK',
            'reason': 'Initial product creation',
            'reference_id': null,
            'created_at': now,
          });
        }
        return id;
      });

      return await getProductById(insertedId);
    } on AppException {
      rethrow;
    } on DatabaseException catch (error) {
      throw LocalDatabaseException(
        'Failed to create product "${normalized.name}".',
        cause: error,
      );
    }
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product) async {
    final productId = product.id;
    if (productId == null) {
      throw const ValidationException('Product ID is required for update.');
    }
    _validateProduct(product);

    final now = DateTime.now().toIso8601String();
    final normalized = product.copyWith(
      name: product.name.trim(),
      sku: _normalizeNullable(product.sku),
      barcode: _normalizeNullable(product.barcode),
      brand: _normalizeNullable(product.brand),
      description: _normalizeNullable(product.description),
      updatedAt: now,
    );

    try {
      await _databaseService.runInTransaction((txn) async {
        final existingRows = await txn.query(
          DatabaseTables.products,
          where: 'id = ?',
          whereArgs: [productId],
          limit: 1,
        );
        if (existingRows.isEmpty) {
          throw NotFoundException('Product #$productId does not exist.');
        }

        await _ensureUniqueBarcodeAndSku(
          txn,
          barcode: normalized.barcode,
          sku: normalized.sku,
          excludeProductId: productId,
        );

        // Stock is deliberately not written here. The editor's copy may be
        // stale (a sale can happen while the form is open), and writing it
        // back would undo that sale. Stock changes go through checkout and
        // inventory adjustments, which read the live value in a transaction.
        final values = normalized.toDbMap()
          ..remove('stock_quantity')
          ..remove('created_at');

        await txn.update(
          DatabaseTables.products,
          values,
          where: 'id = ?',
          whereArgs: [productId],
        );
      });

      return await getProductById(productId);
    } on AppException {
      rethrow;
    } on DatabaseException catch (error) {
      throw LocalDatabaseException(
        'Failed to update product "${normalized.name}".',
        cause: error,
      );
    }
  }

  /// Archives the product instead of deleting the row, so its stock
  /// movement history (which cascades on delete) is kept. Barcode and SKU are
  /// released so they can be reused; past invoices keep their own copies.
  @override
  Future<void> deleteProduct(int id) async {
    try {
      final db = await _databaseService.database;
      final archived = await db.update(
        DatabaseTables.products,
        {
          'is_active': 0,
          'barcode': null,
          'sku': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ? AND is_active = 1',
        whereArgs: [id],
      );
      if (archived == 0) {
        throw NotFoundException('Product #$id was not found.');
      }
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to delete product #$id.',
        cause: error,
      );
    }
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    try {
      final db = await _databaseService.database;
      final rows = await db.query(
        DatabaseTables.categories,
        orderBy: 'name COLLATE NOCASE ASC',
      );
      return rows.map(CategoryModel.fromMap).toList();
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to load categories.',
        cause: error,
      );
    }
  }

  @override
  Future<CategoryModel> createCategory(
    String name, {
    String? description,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Category name cannot be empty.');
    }
    try {
      final db = await _databaseService.database;
      final duplicate = await db.query(
        DatabaseTables.categories,
        where: 'LOWER(name) = LOWER(?)',
        whereArgs: [trimmed],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw DuplicateEntryException('Category "$trimmed" already exists.');
      }

      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseTables.categories, {
        'name': trimmed,
        'description': _normalizeNullable(description),
        'created_at': now,
        'updated_at': now,
      });

      return CategoryModel(
        id: id,
        name: trimmed,
        description: _normalizeNullable(description),
        createdAt: now,
        updatedAt: now,
      );
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to create category "$trimmed".',
        cause: error,
      );
    }
  }

  Future<void> _ensureUniqueBarcodeAndSku(
    Transaction txn, {
    String? barcode,
    String? sku,
    int? excludeProductId,
  }) async {
    if (barcode != null && barcode.isNotEmpty) {
      final rows = await txn.query(
        DatabaseTables.products,
        columns: ['id', 'name'],
        where: excludeProductId == null
            ? 'barcode = ?'
            : 'barcode = ? AND id != ?',
        whereArgs:
            excludeProductId == null ? [barcode] : [barcode, excludeProductId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final existingName = rows.first['name'] as String;
        throw DuplicateEntryException(
          'Barcode "$barcode" is already assigned to "$existingName".',
        );
      }
    }

    if (sku != null && sku.isNotEmpty) {
      final rows = await txn.query(
        DatabaseTables.products,
        columns: ['id', 'name'],
        where: excludeProductId == null ? 'sku = ?' : 'sku = ? AND id != ?',
        whereArgs: excludeProductId == null ? [sku] : [sku, excludeProductId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final existingName = rows.first['name'] as String;
        throw DuplicateEntryException(
          'SKU "$sku" is already assigned to "$existingName".',
        );
      }
    }
  }

  static void _validateProduct(ProductModel product) {
    if (product.name.trim().isEmpty) {
      throw const ValidationException('Product name is required.');
    }
    if (product.purchasePriceMinor < 0) {
      throw const ValidationException('Purchase price cannot be negative.');
    }
    if (product.sellingPriceMinor < 0) {
      throw const ValidationException('Selling price cannot be negative.');
    }
    if (product.minStockLevel < 0) {
      throw const ValidationException('Minimum stock level cannot be negative.');
    }
  }

  static String? _normalizeNullable(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
