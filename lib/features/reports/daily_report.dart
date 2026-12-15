import 'dart:typed_data';

import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:pdf/widgets.dart' as pw;

/// Totals for one business day, used to close the cash drawer.
class DailyReport {
  const DailyReport({
    required this.day,
    required this.salesCount,
    required this.itemsSold,
    required this.grossMinor,
    required this.discountMinor,
    required this.taxMinor,
    required this.salesByMethod,
    required this.refundsByMethod,
    required this.refundCount,
    required this.exchangeCount,
    required this.exchangeCreditMinor,
    required this.returns,
    this.collectionsByMethod = const {},
  });

  final DateTime day;
  final int salesCount;
  final int itemsSold;

  /// Sum of bill totals (after discount, with tax).
  final int grossMinor;
  final int discountMinor;
  final int taxMinor;
  final Map<PaymentMethod, int> salesByMethod;
  final Map<PaymentMethod, int> refundsByMethod;
  final int refundCount;
  final int exchangeCount;
  final int exchangeCreditMinor;
  final List<SaleReturnModel> returns;

  /// Udharo payments customers made today, by method.
  final Map<PaymentMethod, int> collectionsByMethod;

  int get collectionsMinor =>
      collectionsByMethod.values.fold(0, (s, v) => s + v);

  int get refundsMinor => refundsByMethod.values.fold(0, (s, v) => s + v);
  int get netMinor => grossMinor - refundsMinor;

  /// Money that should be in each place at closing (sales minus refunds).
  int netFor(PaymentMethod m) =>
      (salesByMethod[m] ?? 0) - (refundsByMethod[m] ?? 0);

  /// Cash taken today minus cash given back: should be in the drawer on
  /// top of the opening float.
  int get cashExpectedMinor =>
      netFor(PaymentMethod.cash) +
      (collectionsByMethod[PaymentMethod.cash] ?? 0);
}

class DailyReportService {
  DailyReportService(this._db, this._returns);

  final DatabaseService _db;
  final ReturnsService _returns;

  Future<DailyReport> build(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final db = await _db.database;
    final args = [start.toIso8601String(), end.toIso8601String()];

    final rows = await db.rawQuery('''
      SELECT payment_method,
             COUNT(*) AS n,
             SUM(grand_total_minor) AS total,
             SUM(discount_minor) AS discount,
             SUM(tax_minor) AS tax,
             SUM(total_items) AS items
      FROM ${DatabaseTables.sales}
      WHERE created_at >= ? AND created_at < ?
      GROUP BY payment_method
    ''', args);

    var count = 0, items = 0, gross = 0, discount = 0, tax = 0;
    final byMethod = <PaymentMethod, int>{};
    for (final r in rows) {
      int v(String k) => (r[k] as num?)?.toInt() ?? 0;
      final m = PaymentMethod.fromStorage(r['payment_method'] as String);
      byMethod[m] = (byMethod[m] ?? 0) + v('total');
      count += v('n');
      items += v('items');
      gross += v('total');
      discount += v('discount');
      tax += v('tax');
    }

    final returns = await _returns.returnsBetween(start, end);
    final refunds = <PaymentMethod, int>{};
    var refundCount = 0, exchangeCount = 0, exchangeCredit = 0;
    for (final r in returns) {
      if (r.kind == ReturnKind.refund) {
        final m = r.refundMethod ?? PaymentMethod.cash;
        refunds[m] = (refunds[m] ?? 0) + r.amountMinor;
        refundCount++;
      } else {
        exchangeCount++;
        exchangeCredit += r.amountMinor;
      }
    }

    return DailyReport(
      day: start,
      salesCount: count,
      itemsSold: items,
      grossMinor: gross,
      discountMinor: discount,
      taxMinor: tax,
      salesByMethod: byMethod,
      refundsByMethod: refunds,
      refundCount: refundCount,
      exchangeCount: exchangeCount,
      exchangeCreditMinor: exchangeCredit,
      returns: returns,
      collectionsByMethod: await _collections(db, args),
    );
  }

  Future<Map<PaymentMethod, int>> _collections(
    dynamic db,
    List<Object?> args,
  ) async {
    final rows = await db.rawQuery('''
      SELECT method, SUM(amount_minor) AS total
      FROM ${DatabaseTables.customerPayments}
      WHERE created_at >= ? AND created_at < ?
      GROUP BY method
    ''', args) as List<Map<String, Object?>>;
    return {
      for (final r in rows)
        PaymentMethod.fromStorage(r['method']! as String):
            (r['total']! as num).toInt(),
    };
  }

  /// Printable closing slip on the shop's receipt paper.
  Future<Uint8List> pdf(
    DailyReport r, {
    required String storeName,
    required String currencySymbol,
    int? openingCashMinor,
    int? countedCashMinor,
  }) async {
    String money(int v) => MoneyUtils.format(v, currencySymbol: currencySymbol);
    const small = pw.TextStyle(fontSize: 8);
    final bold = pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold);
    pw.Widget row(String a, String b, {bool strong = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(a, style: strong ? bold : small),
              pw.Text(b, style: strong ? bold : small),
            ],
          ),
        );

    final expected = (openingCashMinor ?? 0) + r.cashExpectedMinor;
    final doc = pw.Document(title: 'Day closing ${r.day.formattedDate}');
    doc.addPage(
      pw.Page(
        pageFormat: ReceiptPaper.current.pageFormat,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              storeName.toUpperCase(),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'DAY CLOSING - ${NepaliDate.both(r.day)}',
              textAlign: pw.TextAlign.center,
              style: bold,
            ),
            pw.Text(
              'Printed ${DateTime.now().formattedDateTime}',
              textAlign: pw.TextAlign.center,
              style: small,
            ),
            pw.Divider(thickness: 0.6),
            row('Bills', '${r.salesCount}'),
            row('Items sold', '${r.itemsSold}'),
            row('Discounts given', money(r.discountMinor)),
            row('Tax collected', money(r.taxMinor)),
            row('Sales total', money(r.grossMinor), strong: true),
            pw.Divider(thickness: 0.4),
            for (final m in PaymentMethod.values)
              if ((r.salesByMethod[m] ?? 0) != 0 ||
                  (r.refundsByMethod[m] ?? 0) != 0)
                row(
                  m.label,
                  (r.refundsByMethod[m] ?? 0) == 0
                      ? money(r.salesByMethod[m] ?? 0)
                      : '${money(r.salesByMethod[m] ?? 0)} - '
                          '${money(r.refundsByMethod[m]!)}',
                ),
            pw.Divider(thickness: 0.4),
            row('Refunds (${r.refundCount})', '- ${money(r.refundsMinor)}'),
            if (r.exchangeCount > 0)
              row(
                'Exchanges (${r.exchangeCount})',
                money(r.exchangeCreditMinor),
              ),
            row('Net sales', money(r.netMinor), strong: true),
            pw.Divider(thickness: 0.6),
            if (openingCashMinor != null)
              row('Opening cash', money(openingCashMinor)),
            if (r.collectionsMinor > 0)
              row('Udharo collected', money(r.collectionsMinor)),
            row('Cash in today', money(r.cashExpectedMinor)),
            row('Cash expected in drawer', money(expected), strong: true),
            if (countedCashMinor != null) ...[
              row('Cash counted', money(countedCashMinor)),
              row(
                countedCashMinor - expected >= 0 ? 'Over' : 'Short',
                money((countedCashMinor - expected).abs()),
                strong: true,
              ),
            ],
            pw.SizedBox(height: 16),
            pw.Text('Checked by: ________________', style: small),
          ],
        ),
      ),
    );
    return doc.save();
  }
}
