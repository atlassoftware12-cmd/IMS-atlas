import 'dart:math';

import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository for unique barcode generation, validation, and product linking.
abstract interface class BarcodeRepository {
  ResultFuture<String> generateUniqueBarcode({
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  });

  ResultFuture<ProductModel> assignBarcodeToExistingProduct({
    required int productId,
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  });

  ResultFuture<ProductModel> createProductWithGeneratedBarcode({
    required String name,
    required int sellingPriceMinor,
    required int stockQuantity,
    int? categoryId,
    String? sku,
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  });
}

class BarcodeRepositoryImpl implements BarcodeRepository {
  BarcodeRepositoryImpl({
    required this._databaseService,
    required this._productDataSource,
    Random? random,
  }) : _random = random ?? Random.secure();

  final DatabaseService _databaseService;
  final ProductLocalDataSource _productDataSource;
  final Random _random;

  @override
  ResultFuture<String> generateUniqueBarcode({
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  }) async {
    try {
      final code = await _generateUniqueCode(
        format: format,
        ean13Prefix: ean13Prefix,
      );
      return Right(code);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> assignBarcodeToExistingProduct({
    required int productId,
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  }) async {
    try {
      final existing = await _productDataSource.getProductById(productId);
      if (existing.hasBarcode) {
        throw ValidationException(
          '"${existing.name}" already has barcode "${existing.barcode}". '
          'Use Print Existing Barcode instead of overwriting.',
        );
      }

      final code = await _generateUniqueCode(
        format: format,
        ean13Prefix: ean13Prefix,
      );

      final updated = await _productDataSource.updateProduct(
        existing.copyWith(
          barcode: code,
          barcodeFormat: format.label,
        ),
      );
      return Right(updated);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> createProductWithGeneratedBarcode({
    required String name,
    required int sellingPriceMinor,
    required int stockQuantity,
    int? categoryId,
    String? sku,
    required BarcodeFormatType format,
    String ean13Prefix = '200',
  }) async {
    try {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        throw const ValidationException('Product name is required.');
      }
      if (sellingPriceMinor < 0) {
        throw const ValidationException('Product price cannot be negative.');
      }
      if (stockQuantity < 0) {
        throw const ValidationException('Product quantity cannot be negative.');
      }

      final code = await _generateUniqueCode(
        format: format,
        ean13Prefix: ean13Prefix,
      );

      final resolvedSku = (sku == null || sku.trim().isEmpty)
          ? await _generateUniqueSku()
          : sku.trim();

      final now = DateTime.now().toIso8601String();
      final created = await _productDataSource.createProduct(
        ProductModel(
          name: trimmedName,
          sku: resolvedSku,
          barcode: code,
          barcodeFormat: format.label,
          categoryId: categoryId,
          purchasePriceMinor: sellingPriceMinor,
          sellingPriceMinor: sellingPriceMinor,
          stockQuantity: stockQuantity,
          createdAt: now,
          updatedAt: now,
        ),
      );
      return Right(created);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  Future<String> _generateUniqueCode({
    required BarcodeFormatType format,
    required String ean13Prefix,
  }) async {
    final db = await _databaseService.database;
    final cleanPrefix =
        ean13Prefix.replaceAll(RegExp(r'\D'), '').padRight(3, '0').substring(0, 3);

    for (var attempt = 0; attempt < 25; attempt++) {
      final candidate = switch (format) {
        BarcodeFormatType.ean13 => _buildEan13Candidate(cleanPrefix),
        BarcodeFormatType.code128 => _buildCode128Candidate(),
      };

      if (format == BarcodeFormatType.ean13 &&
          !BarcodeUtils.isValidEan13(candidate)) {
        continue;
      }
      if (format == BarcodeFormatType.code128 &&
          !BarcodeUtils.isValidCode128(candidate)) {
        continue;
      }

      final rows = await db.query(
        DatabaseTables.products,
        columns: ['id'],
        where: 'barcode = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (rows.isEmpty) {
        return candidate;
      }
    }

    throw const DuplicateEntryException(
      'Unable to generate a unique barcode after multiple attempts.',
    );
  }

  String _buildEan13Candidate(String prefix3Digits) {
    // 3 prefix digits + 9 random digits = 12-digit payload + 1 GS1 check digit.
    final buffer = StringBuffer(prefix3Digits);
    for (var i = 0; i < 9; i++) {
      buffer.write(_random.nextInt(10));
    }
    return BarcodeUtils.buildEan13(buffer.toString());
  }

  String _buildCode128Candidate() {
    final millis = DateTime.now().millisecondsSinceEpoch % 100000000;
    final rand = _random.nextInt(900) + 100;
    return 'ATL${millis.toString().padLeft(8, '0')}$rand';
  }

  Future<String> _generateUniqueSku() async {
    final db = await _databaseService.database;
    for (var i = 0; i < 10; i++) {
      final candidate = BarcodeUtils.generateSku(
        sequence: (DateTime.now().millisecondsSinceEpoch % 900000) +
            100000 +
            _random.nextInt(999),
      );
      final rows = await db.query(
        DatabaseTables.products,
        columns: ['id'],
        where: 'sku = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (rows.isEmpty) {
        return candidate;
      }
    }
    return BarcodeUtils.generateSku();
  }
}
