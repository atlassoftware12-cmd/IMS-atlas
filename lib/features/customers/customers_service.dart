import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:equatable/equatable.dart';

/// A customer, or (with the same shape) a supplier.
class PartyModel extends Equatable {
  const PartyModel({
    this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    this.balanceMinor = 0,
  });

  final int? id;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;

  /// Customers: what they owe the shop. Suppliers: what the shop owes them.
  final int balanceMinor;

  factory PartyModel.fromMap(Map<String, Object?> m) => PartyModel(
    id: m['id'] as int?,
    name: m['name']! as String,
    phone: m['phone'] as String?,
    address: m['address'] as String?,
    notes: m['notes'] as String?,
    balanceMinor: (m['balance'] as num?)?.toInt() ?? 0,
  );

  @override
  List<Object?> get props => [id, name, phone, address, notes, balanceMinor];
}

enum LedgerKind { sale, payment, refund }

/// One line in a customer's statement.
class LedgerEntry {
  const LedgerEntry({
    required this.kind,
    required this.at,
    required this.title,
    required this.chargeMinor,
    required this.paidMinor,
    this.saleId,
    this.note,
  });

  final LedgerKind kind;
  final DateTime at;
  final String title;

  /// Adds to what the customer owes.
  final int chargeMinor;

  /// Takes off what the customer owes.
  final int paidMinor;
  final int? saleId;
  final String? note;
}

class StatementModel {
  const StatementModel({required this.customer, required this.entries});

  final PartyModel customer;

  /// Oldest first, with a running balance available via [runningBalances].
  final List<LedgerEntry> entries;

  List<int> get runningBalances {
    var b = 0;
    return [for (final e in entries) b += e.chargeMinor - e.paidMinor];
  }

  int get balanceMinor => runningBalances.isEmpty ? 0 : runningBalances.last;
}

/// Customers and their udharo (credit) accounts.
///
/// What a customer owes = unpaid part of their credit bills
/// - returns taken off their balance - payments they made.
class CustomersService {
  CustomersService(this._db);

  final DatabaseService _db;

  static String get _balanceSql =>
      '''
    COALESCE((SELECT SUM(s.grand_total_minor - s.paid_minor)
              FROM ${DatabaseTables.sales} s
              WHERE s.customer_id = c.id AND s.payment_method = 'credit'), 0)
    - COALESCE((SELECT SUM(r.amount_minor)
                FROM ${DatabaseTables.saleReturns} r
                JOIN ${DatabaseTables.sales} s ON s.id = r.sale_id
                WHERE s.customer_id = c.id AND r.kind = 'refund'
                  AND r.refund_method = 'credit'), 0)
    - COALESCE((SELECT SUM(p.amount_minor)
                FROM ${DatabaseTables.customerPayments} p
                WHERE p.customer_id = c.id), 0)
  ''';

  Future<List<PartyModel>> list({
    String query = '',
    bool owingOnly = false,
  }) async {
    final db = await _db.database;
    final q = query.trim();
    final rows = await db.rawQuery('''
      SELECT c.*, ($_balanceSql) AS balance
      FROM ${DatabaseTables.customers} c
      ${q.isEmpty ? '' : 'WHERE c.name LIKE ? OR c.phone LIKE ?'}
      ORDER BY ${owingOnly ? 'balance DESC,' : ''} c.name COLLATE NOCASE
    ''', q.isEmpty ? null : ['%$q%', '%$q%']);
    final all = rows.map(PartyModel.fromMap).toList();
    return owingOnly ? all.where((c) => c.balanceMinor > 0).toList() : all;
  }

  Future<PartyModel> get(int id) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.*, ($_balanceSql) AS balance
      FROM ${DatabaseTables.customers} c WHERE c.id = ?
    ''',
      [id],
    );
    if (rows.isEmpty) throw NotFoundException('Customer #$id not found.');
    return PartyModel.fromMap(rows.first);
  }

  /// Total udharo across all customers.
  Future<int> totalOwed() async {
    final list = await this.list();
    return list.fold<int>(
      0,
      (s, c) => s + (c.balanceMinor > 0 ? c.balanceMinor : 0),
    );
  }

  Future<PartyModel> save(PartyModel c) async {
    final name = c.name.trim();
    if (name.isEmpty) throw const ValidationException('Enter a name.');
    String? clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
    final now = DateTime.now().toIso8601String();
    final db = await _db.database;
    final data = {
      'name': name,
      'phone': clean(c.phone),
      'address': clean(c.address),
      'notes': clean(c.notes),
      'updated_at': now,
    };
    if (c.id == null) {
      final id = await db.insert(DatabaseTables.customers, {
        ...data,
        'created_at': now,
      });
      return get(id);
    }
    await db.update(
      DatabaseTables.customers,
      data,
      where: 'id = ?',
      whereArgs: [c.id],
    );
    return get(c.id!);
  }

  /// Deleting keeps their old bills (the bills just lose the link).
  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete(DatabaseTables.customers, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> recordPayment({
    required int customerId,
    required int amountMinor,
    PaymentMethod method = PaymentMethod.cash,
    String? note,
    DateTime? at,
  }) async {
    if (amountMinor <= 0) {
      throw const ValidationException('Enter an amount above zero.');
    }
    final db = await _db.database;
    await db.insert(DatabaseTables.customerPayments, {
      'customer_id': customerId,
      'amount_minor': amountMinor,
      'method': method.name,
      'note': note == null || note.trim().isEmpty ? null : note.trim(),
      'created_at': (at ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<void> deletePayment(int paymentId) async {
    final db = await _db.database;
    await db.delete(
      DatabaseTables.customerPayments,
      where: 'id = ?',
      whereArgs: [paymentId],
    );
  }

  /// Payments received in a period, by method (for the day closing).
  Future<Map<PaymentMethod, int>> paymentsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT method, SUM(amount_minor) AS total
      FROM ${DatabaseTables.customerPayments}
      WHERE created_at >= ? AND created_at < ?
      GROUP BY method
    ''',
      [from.toIso8601String(), to.toIso8601String()],
    );
    return {
      for (final r in rows)
        PaymentMethod.fromStorage(r['method']! as String): (r['total']! as num)
            .toInt(),
    };
  }

  /// Every bill, return and payment for [customerId], oldest first.
  Future<StatementModel> statement(int customerId) async {
    final customer = await get(customerId);
    final db = await _db.database;
    final entries = <LedgerEntry>[];

    final sales = await db.query(
      DatabaseTables.sales,
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    for (final s in sales) {
      final credit = s['payment_method'] == 'credit';
      final total = (s['grand_total_minor']! as num).toInt();
      final paid = (s['paid_minor']! as num).toInt();
      entries.add(
        LedgerEntry(
          kind: LedgerKind.sale,
          at: DateTime.parse(s['created_at']! as String),
          title: 'Bill ${s['invoice_number']}',
          // Only credit bills change the balance; others are shown as paid.
          chargeMinor: credit ? total : 0,
          paidMinor: credit ? paid : 0,
          saleId: s['id'] as int?,
          note: credit
              ? (paid > 0 ? 'On credit, part paid' : 'On credit')
              : 'Paid by ${PaymentMethod.fromStorage(s['payment_method']! as String).label}',
        ),
      );
    }

    final refunds = await db.rawQuery(
      '''
      SELECT r.*, s.invoice_number FROM ${DatabaseTables.saleReturns} r
      JOIN ${DatabaseTables.sales} s ON s.id = r.sale_id
      WHERE s.customer_id = ? AND r.kind = 'refund' AND r.refund_method = 'credit'
    ''',
      [customerId],
    );
    for (final r in refunds) {
      entries.add(
        LedgerEntry(
          kind: LedgerKind.refund,
          at: DateTime.parse(r['created_at']! as String),
          title: 'Return ${r['return_number']}',
          chargeMinor: 0,
          paidMinor: (r['amount_minor']! as num).toInt(),
          note: 'Items returned from ${r['invoice_number']}',
        ),
      );
    }

    final payments = await db.query(
      DatabaseTables.customerPayments,
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    for (final p in payments) {
      entries.add(
        LedgerEntry(
          kind: LedgerKind.payment,
          at: DateTime.parse(p['created_at']! as String),
          title: 'Payment received',
          chargeMinor: 0,
          paidMinor: (p['amount_minor']! as num).toInt(),
          note: [
            PaymentMethod.fromStorage(p['method']! as String).label,
            if (p['note'] != null) p['note'],
          ].join(' · '),
        ),
      );
    }

    entries.sort((a, b) => a.at.compareTo(b.at));
    return StatementModel(customer: customer, entries: entries);
  }
}
