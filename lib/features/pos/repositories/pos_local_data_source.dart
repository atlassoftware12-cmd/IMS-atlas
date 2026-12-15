import 'dart:math';

import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:sqflite/sqflite.dart';

/// Local SQLite data source handling atomic POS checkout and invoice storage.
abstract interface class PosLocalDataSource {
  Future<SaleModel> checkout(CheckoutRequest request);
}

class PosLocalDataSourceImpl implements PosLocalDataSource {
  PosLocalDataSourceImpl(this._databaseService, {Random? random})
      : _random = random ?? Random.secure();

  final DatabaseService _databaseService;
  final Random _random;

  @override
  Future<SaleModel> checkout(CheckoutRequest request) async {
    if (request.items.isEmpty) {
      throw const ValidationException('Cannot checkout with an empty cart.');
    }
    if (request.discountMinor < 0) {
      throw const ValidationException('Discount cannot be negative.');
    }
    if (request.taxRateBps < 0) {
      throw const ValidationException('Tax rate cannot be negative.');
    }
    if (request.paymentMethod == PaymentMethod.credit &&
        request.customerId == null) {
      throw const ValidationException(
        'Choose the customer for a credit (udharo) sale.',
      );
    }

    try {
      return await _databaseService.runInTransaction((txn) async {
        final now = DateTime.now();
        final nowIso = now.toIso8601String();

        var subtotalMinor = 0;
        var totalItems = 0;
        final verifiedLines = <({
          int productId,
          String name,
          String? sku,
          String? barcode,
          int unitPriceMinor,
          int quantity,
          int lineTotalMinor,
          int previousStock,
          int newStock,
        })>[];

        for (final item in request.items) {
          if (item.quantity <= 0) {
            throw ValidationException(
              'Invalid quantity (${item.quantity}) for "${item.product.name}".',
            );
          }

          final rows = await txn.query(
            DatabaseTables.products,
            where: 'id = ?',
            whereArgs: [item.productId],
            limit: 1,
          );
          if (rows.isEmpty || rows.first['is_active'] == 0) {
            throw NotFoundException(
              'Product "${item.product.name}" no longer exists.',
            );
          }

          final row = rows.first;
          final liveStock = (row['stock_quantity'] as num).toInt();
          final livePriceMinor = (row['selling_price_minor'] as num).toInt();
          final liveName = row['name'] as String;

          if (!request.allowNegativeStock && liveStock < item.quantity) {
            throw InsufficientStockException(
              'Insufficient stock for "$liveName": available $liveStock, requested ${item.quantity}.',
            );
          }

          final lineTotal = MoneyUtils.lineTotal(livePriceMinor, item.quantity);
          // May go below zero when overselling is allowed; the shortfall is
          // kept so the next restock brings the count back to reality.
          final newStock = liveStock - item.quantity;

          subtotalMinor += lineTotal;
          totalItems += item.quantity;
          verifiedLines.add((
            productId: item.productId,
            name: liveName,
            sku: row['sku'] as String?,
            barcode: row['barcode'] as String?,
            unitPriceMinor: livePriceMinor,
            quantity: item.quantity,
            lineTotalMinor: lineTotal,
            previousStock: liveStock,
            newStock: newStock,
          ));
        }

        if (request.discountMinor > subtotalMinor) {
          throw const ValidationException(
            'Discount cannot exceed the bill subtotal.',
          );
        }

        final taxableMinor = subtotalMinor - request.discountMinor;
        final taxMinor =
            MoneyUtils.calculateTaxFromBps(taxableMinor, request.taxRateBps);
        final grandTotalMinor = taxableMinor + taxMinor;

        if (request.paymentMethod != PaymentMethod.credit &&
            request.paidMinor < grandTotalMinor) {
          throw const ValidationException(
            'Paid amount cannot be less than grand total.',
          );
        }

        final changeMinor = request.paidMinor > grandTotalMinor
            ? request.paidMinor - grandTotalMinor
            : 0;

        final invoiceNumber = await _generateUniqueInvoiceNumber(txn, now);

        final saleId = await txn.insert(DatabaseTables.sales, {
          'invoice_number': invoiceNumber,
          'subtotal_minor': subtotalMinor,
          'discount_minor': request.discountMinor,
          'tax_rate_bps': request.taxRateBps,
          'tax_minor': taxMinor,
          'grand_total_minor': grandTotalMinor,
          'paid_minor': request.paidMinor,
          'change_minor': changeMinor,
          'payment_method': request.paymentMethod.name,
          'total_items': totalItems,
          'customer_name': _cleanNullable(request.customerName),
          'customer_id': request.customerId,
          'notes': _cleanNullable(request.notes),
          'created_at': nowIso,
        });

        final savedItems = <SaleItemModel>[];

        for (final line in verifiedLines) {
          final itemId = await txn.insert(DatabaseTables.saleItems, {
            'sale_id': saleId,
            'product_id': line.productId,
            'product_name': line.name,
            'sku': line.sku,
            'barcode': line.barcode,
            'unit_price_minor': line.unitPriceMinor,
            'quantity': line.quantity,
            'line_total_minor': line.lineTotalMinor,
          });

          savedItems.add(
            SaleItemModel(
              id: itemId,
              saleId: saleId,
              productId: line.productId,
              productName: line.name,
              sku: line.sku,
              barcode: line.barcode,
              unitPriceMinor: line.unitPriceMinor,
              quantity: line.quantity,
              lineTotalMinor: line.lineTotalMinor,
            ),
          );

          await txn.update(
            DatabaseTables.products,
            {
              'stock_quantity': line.newStock,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: [line.productId],
          );

          await txn.insert(DatabaseTables.stockMovements, {
            'product_id': line.productId,
            'previous_quantity': line.previousStock,
            'new_quantity': line.newStock,
            'quantity_changed': line.newStock - line.previousStock,
            'transaction_type': 'SALE',
            'reason': 'POS Sale',
            'reference_id': invoiceNumber,
            'created_at': nowIso,
          });
        }

        return SaleModel(
          id: saleId,
          invoiceNumber: invoiceNumber,
          subtotalMinor: subtotalMinor,
          discountMinor: request.discountMinor,
          taxRateBps: request.taxRateBps,
          taxMinor: taxMinor,
          grandTotalMinor: grandTotalMinor,
          paidMinor: request.paidMinor,
          changeMinor: changeMinor,
          paymentMethod: request.paymentMethod,
          totalItems: totalItems,
          customerName: _cleanNullable(request.customerName),
          customerId: request.customerId,
          notes: _cleanNullable(request.notes),
          createdAt: nowIso,
          items: savedItems,
        );
      });
    } on AppException {
      rethrow;
    } on DatabaseException catch (error) {
      throw LocalDatabaseException(
        'Checkout transaction failed.',
        cause: error,
      );
    }
  }

  Future<String> _generateUniqueInvoiceNumber(
    Transaction txn,
    DateTime now,
  ) async {
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final timePart =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';

    for (var i = 0; i < 15; i++) {
      final suffix = (_random.nextInt(9000) + 1000).toString();
      final candidate = 'INV-$datePart-$timePart-$suffix';
      final rows = await txn.query(
        DatabaseTables.sales,
        columns: ['id'],
        where: 'invoice_number = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (rows.isEmpty) {
        return candidate;
      }
    }

    throw const DuplicateEntryException('Failed to generate unique invoice ID.');
  }

  static String? _cleanNullable(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
