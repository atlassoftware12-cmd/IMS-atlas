import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';

class PurchaseItemModel {
  const PurchaseItemModel({
    this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCostMinor,
  });

  final int? productId;
  final String productName;
  final int quantity;
  final int unitCostMinor;

  int get lineTotalMinor => quantity * unitCostMinor;

  factory PurchaseItemModel.fromMap(Map<String, Object?> m) =>
      PurchaseItemModel(
        productId: m['product_id'] as int?,
        productName: m['product_name']! as String,
        quantity: (m['quantity']! as num).toInt(),
        unitCostMinor: (m['unit_cost_minor']! as num).toInt(),
      );
}

class PurchaseModel {
  const PurchaseModel({
    this.id,
    this.supplierId,
    this.supplierName,
    this.billNumber,
    required this.totalMinor,
    required this.paidMinor,
    required this.totalItems,
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  final int? id;
  final int? supplierId;
  final String? supplierName;
  final String? billNumber;
  final int totalMinor;
  final int paidMinor;
  final int totalItems;
  final String? notes;
  final DateTime createdAt;
  final List<PurchaseItemModel> items;

  int get dueMinor => totalMinor - paidMinor;

  factory PurchaseModel.fromMap(
    Map<String, Object?> m, {
    List<PurchaseItemModel> items = const [],
  }) =>
      PurchaseModel(
        id: m['id'] as int?,
        supplierId: m['supplier_id'] as int?,
        supplierName: m['supplier_name'] as String?,
        billNumber: m['bill_number'] as String?,
        totalMinor: (m['total_minor']! as num).toInt(),
        paidMinor: (m['paid_minor']! as num).toInt(),
        totalItems: (m['total_items']! as num).toInt(),
        notes: m['notes'] as String?,
        createdAt: DateTime.parse(m['created_at']! as String),
        items: items,
      );
}

/// One line being bought.
typedef PurchaseLine = ({ProductModel product, int quantity, int unitCostMinor});

/// Stock bought from suppliers, and what the shop still owes them.
class PurchasesService {
  PurchasesService(this._db);

  final DatabaseService _db;

  static String get _supplierBalanceSql => '''
    COALESCE((SELECT SUM(p.total_minor - p.paid_minor)
              FROM ${DatabaseTables.purchases} p
              WHERE p.supplier_id = c.id), 0)
    - COALESCE((SELECT SUM(sp.amount_minor)
                FROM ${DatabaseTables.supplierPayments} sp
                WHERE sp.supplier_id = c.id), 0)
  ''';

  // ---- Suppliers ----

  Future<List<PartyModel>> suppliers({String query = ''}) async {
    final db = await _db.database;
    final q = query.trim();
    final rows = await db.rawQuery('''
      SELECT c.*, ($_supplierBalanceSql) AS balance
      FROM ${DatabaseTables.suppliers} c
      ${q.isEmpty ? '' : 'WHERE c.name LIKE ? OR c.phone LIKE ?'}
      ORDER BY c.name COLLATE NOCASE
    ''', q.isEmpty ? null : ['%$q%', '%$q%']);
    return rows.map(PartyModel.fromMap).toList();
  }

  Future<PartyModel> supplier(int id) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT c.*, ($_supplierBalanceSql) AS balance
      FROM ${DatabaseTables.suppliers} c WHERE c.id = ?
    ''', [id]);
    if (rows.isEmpty) throw NotFoundException('Supplier #$id not found.');
    return PartyModel.fromMap(rows.first);
  }

  Future<PartyModel> saveSupplier(PartyModel s) async {
    final name = s.name.trim();
    if (name.isEmpty) throw const ValidationException('Enter a name.');
    String? clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
    final now = DateTime.now().toIso8601String();
    final db = await _db.database;
    final data = {
      'name': name,
      'phone': clean(s.phone),
      'address': clean(s.address),
      'notes': clean(s.notes),
      'updated_at': now,
    };
    if (s.id == null) {
      final id = await db.insert(
        DatabaseTables.suppliers,
        {...data, 'created_at': now},
      );
      return supplier(id);
    }
    await db.update(
      DatabaseTables.suppliers,
      data,
      where: 'id = ?',
      whereArgs: [s.id],
    );
    return supplier(s.id!);
  }

  Future<void> deleteSupplier(int id) async {
    final db = await _db.database;
    await db.delete(DatabaseTables.suppliers, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> paySupplier({
    required int supplierId,
    required int amountMinor,
    PaymentMethod method = PaymentMethod.cash,
    String? note,
  }) async {
    if (amountMinor <= 0) {
      throw const ValidationException('Enter an amount above zero.');
    }
    final db = await _db.database;
    await db.insert(DatabaseTables.supplierPayments, {
      'supplier_id': supplierId,
      'amount_minor': amountMinor,
      'method': method.name,
      'note': note,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---- Purchases ----

  Future<List<PurchaseModel>> purchases({int? supplierId, int limit = 200}) async {
    final db = await _db.database;
    final rows = await db.query(
      DatabaseTables.purchases,
      where: supplierId == null ? null : 'supplier_id = ?',
      whereArgs: supplierId == null ? null : [supplierId],
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r['id']! as int).toList();
    final itemRows = await db.query(
      DatabaseTables.purchaseItems,
      where: 'purchase_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final byId = <int, List<PurchaseItemModel>>{};
    for (final r in itemRows) {
      (byId[r['purchase_id']! as int] ??= []).add(PurchaseItemModel.fromMap(r));
    }
    return [
      for (final r in rows)
        PurchaseModel.fromMap(r, items: byId[r['id']! as int] ?? const []),
    ];
  }

  /// Saves a purchase in one transaction: adds the stock, logs each stock
  /// movement and, when [updateCost] is on, sets each product's cost price
  /// to what was just paid, so profit reports use the real cost.
  Future<PurchaseModel> createPurchase({
    PartyModel? supplier,
    String? billNumber,
    required List<PurchaseLine> lines,
    int paidMinor = 0,
    String? notes,
    bool updateCost = true,
    DateTime? at,
  }) async {
    final wanted = lines.where((l) => l.quantity > 0).toList();
    if (wanted.isEmpty) {
      throw const ValidationException('Add at least one item.');
    }
    if (wanted.any((l) => l.unitCostMinor < 0 || l.product.id == null)) {
      throw const ValidationException('Check the items and their costs.');
    }
    final total = wanted.fold<int>(0, (s, l) => s + l.quantity * l.unitCostMinor);
    if (paidMinor < 0 || paidMinor > total) {
      throw const ValidationException(
        'Paid amount must be between zero and the bill total.',
      );
    }
    final when = (at ?? DateTime.now()).toIso8601String();
    String? clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();

    return _db.runInTransaction((txn) async {
      final purchaseId = await txn.insert(DatabaseTables.purchases, {
        'supplier_id': supplier?.id,
        'supplier_name': clean(supplier?.name),
        'bill_number': clean(billNumber),
        'total_minor': total,
        'paid_minor': paidMinor,
        'total_items': wanted.fold<int>(0, (s, l) => s + l.quantity),
        'notes': clean(notes),
        'created_at': when,
      });
      final reference = clean(billNumber) ?? 'PUR-$purchaseId';

      for (final l in wanted) {
        await txn.insert(DatabaseTables.purchaseItems, {
          'purchase_id': purchaseId,
          'product_id': l.product.id,
          'product_name': l.product.name,
          'quantity': l.quantity,
          'unit_cost_minor': l.unitCostMinor,
          'line_total_minor': l.quantity * l.unitCostMinor,
        });
        final rows = await txn.query(
          DatabaseTables.products,
          columns: ['stock_quantity'],
          where: 'id = ?',
          whereArgs: [l.product.id],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw NotFoundException('"${l.product.name}" no longer exists.');
        }
        final before = (rows.first['stock_quantity']! as num).toInt();
        final after = before + l.quantity;
        await txn.update(
          DatabaseTables.products,
          {
            'stock_quantity': after,
            if (updateCost) 'purchase_price_minor': l.unitCostMinor,
            'updated_at': when,
          },
          where: 'id = ?',
          whereArgs: [l.product.id],
        );
        await txn.insert(DatabaseTables.stockMovements, {
          'product_id': l.product.id,
          'previous_quantity': before,
          'new_quantity': after,
          'quantity_changed': l.quantity,
          'transaction_type': 'PURCHASE',
          'reason': supplier == null
              ? 'Purchase'
              : 'Purchase from ${supplier.name.trim()}',
          'reference_id': reference,
          'created_at': when,
        });
      }

      final rows = await txn.query(
        DatabaseTables.purchases,
        where: 'id = ?',
        whereArgs: [purchaseId],
      );
      return PurchaseModel.fromMap(rows.first, items: [
        for (final l in wanted)
          PurchaseItemModel(
            productId: l.product.id,
            productName: l.product.name,
            quantity: l.quantity,
            unitCostMinor: l.unitCostMinor,
          ),
      ]);
    });
  }
}
