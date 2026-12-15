import 'dart:convert';
import 'dart:typed_data';

import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/core/utils/app_constants.dart';

/// Thrown when a file is not an AtlasIMS backup or cannot be restored.
class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What a backup file holds, shown before restoring it.
class BackupSummary {
  const BackupSummary({
    required this.createdAt,
    required this.storeName,
    required this.products,
    required this.sales,
  });

  final DateTime? createdAt;
  final String? storeName;
  final int products;
  final int sales;
}

/// Saves the whole shop (products, stock, sales, returns, settings) into
/// one file, and restores it on this or another device.
class BackupService {
  BackupService(this._db, this._prefs);

  final DatabaseService _db;
  final PreferencesService _prefs;

  static const _format = 'atlasims-backup';

  /// Parents first, so restoring in this order keeps every reference valid.
  static const _tables = [
    DatabaseTables.settings,
    DatabaseTables.categories,
    DatabaseTables.products,
    DatabaseTables.customers,
    DatabaseTables.suppliers,
    DatabaseTables.sales,
    DatabaseTables.saleItems,
    DatabaseTables.stockMovements,
    DatabaseTables.saleReturns,
    DatabaseTables.saleReturnItems,
    DatabaseTables.customerPayments,
    DatabaseTables.purchases,
    DatabaseTables.purchaseItems,
    DatabaseTables.supplierPayments,
  ];

  /// Suggested file name, e.g. AtlasIMS-backup-2026-12-15.json
  static String fileName(DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'AtlasIMS-backup-${now.year}-${two(now.month)}-${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}.json';
  }

  Future<Uint8List> export() async {
    final db = await _db.database;
    final tables = <String, List<Map<String, Object?>>>{};
    for (final t in _tables) {
      tables[t] = await db.query(t, orderBy: 'id ASC');
    }
    final data = {
      'format': _format,
      'app_version': AppConstants.appVersion,
      'schema_version': AppConstants.databaseVersion,
      'created_at': DateTime.now().toIso8601String(),
      'tables': tables,
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(data)));
  }

  /// Call after the file was written, so the reminder resets.
  Future<void> markBackedUp() => _prefs.setLastBackupAt(DateTime.now());

  DateTime? get lastBackupAt => _prefs.getLastBackupAt();

  /// Days since the last backup, or null if never backed up.
  int? get daysSinceBackup {
    final last = lastBackupAt;
    return last == null ? null : DateTime.now().difference(last).inDays;
  }

  Map<String, dynamic> _decode(Uint8List bytes) {
    try {
      final data = jsonDecode(utf8.decode(bytes));
      if (data is Map<String, dynamic> &&
          data['format'] == _format &&
          data['tables'] is Map<String, dynamic>) {
        final version = (data['schema_version'] as num?)?.toInt() ?? 0;
        if (version > AppConstants.databaseVersion) {
          throw const BackupException(
            'This backup is from a newer AtlasIMS. Update the app first, '
            'then restore it.',
          );
        }
        return data;
      }
    } on BackupException {
      rethrow;
    } on Object {
      // Falls through to the message below.
    }
    throw const BackupException(
      'This file is not an AtlasIMS backup. Choose a file named '
      'AtlasIMS-backup-….json',
    );
  }

  BackupSummary inspect(Uint8List bytes) {
    final data = _decode(bytes);
    final tables = data['tables'] as Map<String, dynamic>;
    int count(String t) => (tables[t] as List?)?.length ?? 0;
    final settings = tables[DatabaseTables.settings] as List?;
    return BackupSummary(
      createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
      storeName: settings == null || settings.isEmpty
          ? null
          : (settings.first as Map)['store_name'] as String?,
      products: count(DatabaseTables.products),
      sales: count(DatabaseTables.sales),
    );
  }

  /// Replaces everything on this device with the backup. All or nothing:
  /// if any row fails, the old data stays as it was.
  Future<void> restore(Uint8List bytes) async {
    final data = _decode(bytes);
    final tables = data['tables'] as Map<String, dynamic>;
    final db = await _db.database;

    // Only copy columns this version knows, so older backups still fit.
    final columns = <String, Set<String>>{};
    for (final t in _tables) {
      final info = await db.rawQuery('PRAGMA table_info($t)');
      columns[t] = {for (final c in info) c['name'] as String};
    }

    await db.transaction((txn) async {
      for (final t in _tables.reversed) {
        await txn.delete(t);
      }
      for (final t in _tables) {
        final rows = tables[t] as List? ?? const [];
        final batch = txn.batch();
        for (final row in rows) {
          final clean = <String, Object?>{
            for (final e in (row as Map<String, dynamic>).entries)
              if (columns[t]!.contains(e.key)) e.key: e.value,
          };
          batch.insert(t, clean);
        }
        await batch.commit(noResult: true);
      }
      // Keep the single settings row, even if the backup had none.
      final hasSettings =
          (await txn.query(DatabaseTables.settings, limit: 1)).isNotEmpty;
      if (!hasSettings) {
        await txn.insert(DatabaseTables.settings, {
          'id': 1,
          'store_name': AppConstants.defaultStoreName,
          'currency_symbol': AppConstants.defaultCurrencySymbol,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }
}
