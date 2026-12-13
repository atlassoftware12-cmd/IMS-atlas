import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';

/// Local SQLite data source for reading completed sales and invoice items.
abstract interface class SalesLocalDataSource {
  Future<List<SaleModel>> getSales({
    String? searchQuery,
    PaymentMethod? paymentMethod,
  });

  Future<SaleModel> getSaleById(int saleId);
}

class SalesLocalDataSourceImpl implements SalesLocalDataSource {
  const SalesLocalDataSourceImpl(this._databaseService);

  final DatabaseService _databaseService;

  @override
  Future<List<SaleModel>> getSales({
    String? searchQuery,
    PaymentMethod? paymentMethod,
  }) async {
    try {
      final db = await _databaseService.database;
      final whereClauses = <String>[];
      final whereArgs = <Object?>[];

      final trimmed = searchQuery?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        final pattern = '%$trimmed%';
        whereClauses.add('(invoice_number LIKE ? OR customer_name LIKE ?)');
        whereArgs.addAll([pattern, pattern]);
      }

      if (paymentMethod != null) {
        whereClauses.add('payment_method = ?');
        whereArgs.add(paymentMethod.name);
      }

      final rows = await db.query(
        DatabaseTables.sales,
        where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
        whereArgs: whereArgs.isEmpty ? null : whereArgs,
        orderBy: 'created_at DESC, id DESC',
      );

      if (rows.isEmpty) return const [];

      final saleIds = rows.map((r) => r['id'] as int).toList();
      final placeholders = List.filled(saleIds.length, '?').join(', ');
      final itemRows = await db.query(
        DatabaseTables.saleItems,
        where: 'sale_id IN ($placeholders)',
        whereArgs: saleIds,
        orderBy: 'id ASC',
      );

      final itemsBySaleId = <int, List<SaleItemModel>>{};
      for (final itemRow in itemRows) {
        final item = SaleItemModel.fromMap(itemRow);
        final sid = item.saleId;
        if (sid != null) {
          (itemsBySaleId[sid] ??= []).add(item);
        }
      }

      return rows.map((row) {
        final id = row['id'] as int;
        return SaleModel.fromMap(row, items: itemsBySaleId[id] ?? const []);
      }).toList();
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to load sales history.',
        cause: error,
      );
    }
  }

  @override
  Future<SaleModel> getSaleById(int saleId) async {
    try {
      final db = await _databaseService.database;
      final saleRows = await db.query(
        DatabaseTables.sales,
        where: 'id = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (saleRows.isEmpty) {
        throw NotFoundException('Invoice #$saleId was not found.');
      }

      final itemRows = await db.query(
        DatabaseTables.saleItems,
        where: 'sale_id = ?',
        whereArgs: [saleId],
        orderBy: 'id ASC',
      );

      return SaleModel.fromMap(
        saleRows.first,
        items: itemRows.map(SaleItemModel.fromMap).toList(),
      );
    } on AppException {
      rethrow;
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to load invoice #$saleId.',
        cause: error,
      );
    }
  }
}
