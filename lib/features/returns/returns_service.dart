import 'dart:math';

import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:equatable/equatable.dart';
import 'package:sqflite/sqflite.dart';

/// What happens to the money for returned items.
enum ReturnKind {
  /// Money goes back to the customer.
  refund('Refund'),

  /// The value becomes credit towards new items on a new bill.
  exchange('Exchange');

  const ReturnKind(this.label);
  final String label;

  static ReturnKind fromStorage(String raw) => ReturnKind.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => ReturnKind.refund,
      );
}

class ReturnItemModel extends Equatable {
  const ReturnItemModel({
    this.saleItemId,
    this.productId,
    required this.productName,
    required this.quantity,
    required this.amountMinor,
  });

  final int? saleItemId;
  final int? productId;
  final String productName;
  final int quantity;
  final int amountMinor;

  factory ReturnItemModel.fromMap(Map<String, dynamic> m) => ReturnItemModel(
        saleItemId: m['sale_item_id'] as int?,
        productId: m['product_id'] as int?,
        productName: m['product_name'] as String,
        quantity: (m['quantity'] as num).toInt(),
        amountMinor: (m['amount_minor'] as num).toInt(),
      );

  @override
  List<Object?> get props =>
      [saleItemId, productId, productName, quantity, amountMinor];
}

class SaleReturnModel extends Equatable {
  const SaleReturnModel({
    this.id,
    required this.saleId,
    required this.returnNumber,
    required this.kind,
    required this.amountMinor,
    this.refundMethod,
    required this.restocked,
    this.reason,
    required this.createdAt,
    this.items = const [],
    this.invoiceNumber,
  });

  final int? id;
  final int saleId;
  final String returnNumber;
  final ReturnKind kind;

  /// Refund paid out, or for an exchange the credit given (before tax).
  final int amountMinor;
  final PaymentMethod? refundMethod;
  final bool restocked;
  final String? reason;
  final String createdAt;
  final List<ReturnItemModel> items;
  final String? invoiceNumber;

  int get totalQuantity => items.fold(0, (s, i) => s + i.quantity);

  factory SaleReturnModel.fromMap(
    Map<String, dynamic> m, {
    List<ReturnItemModel> items = const [],
  }) {
    final method = m['refund_method'] as String?;
    return SaleReturnModel(
      id: m['id'] as int?,
      saleId: m['sale_id'] as int,
      returnNumber: m['return_number'] as String,
      kind: ReturnKind.fromStorage(m['kind'] as String),
      amountMinor: (m['amount_minor'] as num).toInt(),
      refundMethod: method == null ? null : PaymentMethod.fromStorage(method),
      restocked: (m['restocked'] as int? ?? 1) == 1,
      reason: m['reason'] as String?,
      createdAt: m['created_at'] as String,
      items: items,
      invoiceNumber: m['invoice_number'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        saleId,
        returnNumber,
        kind,
        amountMinor,
        refundMethod,
        restocked,
        reason,
        createdAt,
        items,
      ];
}

/// One line the cashier wants to take back.
typedef ReturnLine = ({SaleItemModel item, int quantity});

/// Records returns, refunds and exchanges, and puts stock back.
class ReturnsService {
  ReturnsService(this._db, {Random? random})
      : _random = random ?? Random.secure();

  final DatabaseService _db;
  final Random _random;

  /// Value of [lines] for [sale]. A refund gives back what the customer
  /// actually paid for those units (their share of discount and tax). An
  /// exchange credit is the pre-tax value, because the new bill adds tax.
  static int valueOf(SaleModel sale, List<ReturnLine> lines, ReturnKind kind) {
    if (sale.subtotalMinor <= 0) return 0;
    final gross = lines.fold<int>(
      0,
      (s, l) => s + l.item.unitPriceMinor * l.quantity,
    );
    final ratio = kind == ReturnKind.refund
        ? sale.grandTotalMinor / sale.subtotalMinor
        : (sale.subtotalMinor - sale.discountMinor) / sale.subtotalMinor;
    return (gross * ratio).round();
  }

  /// Units already returned, by sale item id.
  Future<Map<int, int>> returnedQuantities(int saleId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT ri.sale_item_id AS id, SUM(ri.quantity) AS qty
      FROM ${DatabaseTables.saleReturnItems} ri
      JOIN ${DatabaseTables.saleReturns} r ON r.id = ri.return_id
      WHERE r.sale_id = ? AND ri.sale_item_id IS NOT NULL
      GROUP BY ri.sale_item_id
    ''', [saleId]);
    return {
      for (final r in rows) r['id'] as int: (r['qty'] as num).toInt(),
    };
  }

  Future<List<SaleReturnModel>> returnsForSale(int saleId) =>
      _query('r.sale_id = ?', [saleId]);

  /// Returns made between [from] (inclusive) and [to] (exclusive).
  Future<List<SaleReturnModel>> returnsBetween(DateTime from, DateTime to) =>
      _query('r.created_at >= ? AND r.created_at < ?', [
        from.toIso8601String(),
        to.toIso8601String(),
      ]);

  Future<List<SaleReturnModel>> _query(String where, List<Object?> args) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT r.*, s.invoice_number
      FROM ${DatabaseTables.saleReturns} r
      JOIN ${DatabaseTables.sales} s ON s.id = r.sale_id
      WHERE $where
      ORDER BY r.created_at ASC, r.id ASC
    ''', args);
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r['id'] as int).toList();
    final itemRows = await db.query(
      DatabaseTables.saleReturnItems,
      where: 'return_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final byReturn = <int, List<ReturnItemModel>>{};
    for (final r in itemRows) {
      (byReturn[r['return_id'] as int] ??= []).add(ReturnItemModel.fromMap(r));
    }
    return [
      for (final r in rows)
        SaleReturnModel.fromMap(r, items: byReturn[r['id'] as int] ?? const []),
    ];
  }

  /// Records a return in one transaction: checks nothing is returned twice,
  /// puts stock back when [restock] is on, and logs the stock movement.
  Future<SaleReturnModel> createReturn({
    required SaleModel sale,
    required List<ReturnLine> lines,
    required ReturnKind kind,
    PaymentMethod? refundMethod,
    bool restock = true,
    String? reason,
  }) async {
    final wanted = lines.where((l) => l.quantity > 0).toList();
    if (wanted.isEmpty) {
      throw const ValidationException('Choose at least one item to return.');
    }
    final saleId = sale.id;
    if (saleId == null) {
      throw const ValidationException('This sale has not been saved.');
    }

    final already = await returnedQuantities(saleId);
    for (final l in wanted) {
      final left = l.item.quantity - (already[l.item.id] ?? 0);
      if (l.quantity > left) {
        throw ValidationException(
          'Only $left of "${l.item.productName}" can still be returned.',
        );
      }
    }

    // Never give back more than was paid across all returns of this sale.
    final previous = await returnsForSale(saleId);
    final paidBack = previous
        .where((r) => r.kind == ReturnKind.refund)
        .fold<int>(0, (s, r) => s + r.amountMinor);
    var amount = valueOf(sale, wanted, kind);
    if (kind == ReturnKind.refund) {
      amount = min(amount, max(0, sale.grandTotalMinor - paidBack));
    }

    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final cleanReason = reason?.trim().isEmpty ?? true ? null : reason!.trim();

    return _db.runInTransaction((txn) async {
      final number = await _uniqueNumber(txn, now);
      final returnId = await txn.insert(DatabaseTables.saleReturns, {
        'sale_id': saleId,
        'return_number': number,
        'kind': kind.name,
        'amount_minor': amount,
        'refund_method': kind == ReturnKind.refund
            ? (refundMethod ?? sale.paymentMethod).name
            : null,
        'restocked': restock ? 1 : 0,
        'reason': cleanReason,
        'created_at': nowIso,
      });

      final saved = <ReturnItemModel>[];
      for (final l in wanted) {
        final lineAmount = valueOf(sale, [l], kind);
        await txn.insert(DatabaseTables.saleReturnItems, {
          'return_id': returnId,
          'sale_item_id': l.item.id,
          'product_id': l.item.productId,
          'product_name': l.item.productName,
          'quantity': l.quantity,
          'amount_minor': lineAmount,
        });
        saved.add(ReturnItemModel(
          saleItemId: l.item.id,
          productId: l.item.productId,
          productName: l.item.productName,
          quantity: l.quantity,
          amountMinor: lineAmount,
        ));

        final productId = l.item.productId;
        if (!restock || productId == null) continue;
        final rows = await txn.query(
          DatabaseTables.products,
          columns: ['stock_quantity'],
          where: 'id = ?',
          whereArgs: [productId],
          limit: 1,
        );
        if (rows.isEmpty) continue; // Product deleted since the sale.
        final before = (rows.first['stock_quantity'] as num).toInt();
        final after = before + l.quantity;
        await txn.update(
          DatabaseTables.products,
          {'stock_quantity': after, 'updated_at': nowIso},
          where: 'id = ?',
          whereArgs: [productId],
        );
        await txn.insert(DatabaseTables.stockMovements, {
          'product_id': productId,
          'previous_quantity': before,
          'new_quantity': after,
          'quantity_changed': l.quantity,
          'transaction_type': 'RETURN',
          'reason': '${kind.label} of ${sale.invoiceNumber}',
          'reference_id': number,
          'created_at': nowIso,
        });
      }

      return SaleReturnModel(
        id: returnId,
        saleId: saleId,
        returnNumber: number,
        kind: kind,
        amountMinor: amount,
        refundMethod: kind == ReturnKind.refund
            ? (refundMethod ?? sale.paymentMethod)
            : null,
        restocked: restock,
        reason: cleanReason,
        createdAt: nowIso,
        items: saved,
        invoiceNumber: sale.invoiceNumber,
      );
    });
  }

  Future<String> _uniqueNumber(Transaction txn, DateTime now) async {
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${now.year}${two(now.month)}${two(now.day)}';
    for (var i = 0; i < 15; i++) {
      final candidate = 'RET-$date-${_random.nextInt(90000) + 10000}';
      final rows = await txn.query(
        DatabaseTables.saleReturns,
        columns: ['id'],
        where: 'return_number = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (rows.isEmpty) return candidate;
    }
    throw const DuplicateEntryException('Could not create a return number.');
  }
}
