import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/features/dashboard/model/dashboard_stats_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';

/// Computes real-time dashboard analytics directly from SQLite tables.
abstract interface class DashboardLocalDataSource {
  Future<DashboardStatsModel> loadDashboardStats();
}

class DashboardLocalDataSourceImpl implements DashboardLocalDataSource {
  const DashboardLocalDataSourceImpl(this._databaseService);

  final DatabaseService _databaseService;

  @override
  Future<DashboardStatsModel> loadDashboardStats() async {
    try {
      final db = await _databaseService.database;

      // 1. Product & stock summary
      final productSummary = await db.rawQuery('''
        SELECT
          COUNT(*) AS total_products,
          COALESCE(SUM(stock_quantity), 0) AS total_stock_items
        FROM ${DatabaseTables.products}
        WHERE is_active = 1
      ''');

      final totalProducts =
          (productSummary.first['total_products'] as num).toInt();
      final totalStockItems =
          (productSummary.first['total_stock_items'] as num).toInt();

      // 2. Low-stock & out-of-stock products
      final lowStockRows = await db.rawQuery('''
        SELECT p.*, c.name AS category_name
        FROM ${DatabaseTables.products} p
        LEFT JOIN ${DatabaseTables.categories} c ON p.category_id = c.id
        WHERE p.is_active = 1
          AND p.stock_quantity > 0 AND p.stock_quantity <= p.min_stock_level
        ORDER BY p.stock_quantity ASC, p.name ASC
      ''');
      final outOfStockRows = await db.rawQuery('''
        SELECT p.*, c.name AS category_name
        FROM ${DatabaseTables.products} p
        LEFT JOIN ${DatabaseTables.categories} c ON p.category_id = c.id
        WHERE p.is_active = 1 AND p.stock_quantity <= 0
        ORDER BY p.name ASC
      ''');

      // 3. Revenue & Today's sales
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfToday =
          DateTime(now.year, now.month, now.day, 23, 59, 59, 999)
              .toIso8601String();

      final totalRevRows = await db.rawQuery('''
        SELECT COALESCE(SUM(grand_total_minor), 0) AS total_revenue
        FROM ${DatabaseTables.sales}
      ''');
      final totalRevenueMinor =
          (totalRevRows.first['total_revenue'] as num).toInt();

      final todayRows = await db.rawQuery('''
        SELECT
          COUNT(*) AS today_count,
          COALESCE(SUM(grand_total_minor), 0) AS today_revenue
        FROM ${DatabaseTables.sales}
        WHERE created_at >= ? AND created_at <= ?
      ''', [startOfToday, endOfToday]);
      final todaySalesCount = (todayRows.first['today_count'] as num).toInt();
      final todayRevenueMinor =
          (todayRows.first['today_revenue'] as num).toInt();

      // 4. Recent 5 sales
      final recentSaleRows = await db.query(
        DatabaseTables.sales,
        orderBy: 'created_at DESC, id DESC',
        limit: 5,
      );
      final recentSales = recentSaleRows
          .map((row) => SaleModel.fromMap(row))
          .toList();

      // 5. Top 5 selling products
      final topRows = await db.rawQuery('''
        SELECT
          product_name,
          COALESCE(SUM(quantity), 0) AS total_qty,
          COALESCE(SUM(line_total_minor), 0) AS total_rev
        FROM ${DatabaseTables.saleItems}
        GROUP BY product_name
        ORDER BY total_qty DESC, total_rev DESC
        LIMIT 5
      ''');
      final topSelling = topRows
          .map(
            (r) => TopSellingProduct(
              productName: r['product_name'] as String,
              quantitySold: (r['total_qty'] as num).toInt(),
              revenueMinor: (r['total_rev'] as num).toInt(),
            ),
          )
          .toList();

      // 6. Last 7 days daily sales chart
      final sevenDaysAgo = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));
      final weekSalesRows = await db.query(
        DatabaseTables.sales,
        columns: ['grand_total_minor', 'created_at'],
        where: 'created_at >= ?',
        whereArgs: [sevenDaysAgo.toIso8601String()],
      );

      final buckets = <String, ({int revenue, int count})>{};
      final labels = <String>[];
      for (var i = 0; i < 7; i++) {
        final d = sevenDaysAgo.add(Duration(days: i));
        final key =
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        buckets[key] = (revenue: 0, count: 0);
        labels.add(key);
      }

      for (final row in weekSalesRows) {
        final parsed = DateTime.tryParse(row['created_at'] as String);
        if (parsed == null) continue;
        final key =
            '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
        final existing = buckets[key];
        if (existing != null) {
          buckets[key] = (
            revenue:
                existing.revenue + (row['grand_total_minor'] as num).toInt(),
            count: existing.count + 1,
          );
        }
      }

      final last7Days = labels.map((key) {
        final bucket = buckets[key]!;
        final shortLabel = key.substring(5); // MM-DD
        return DailySalesPoint(
          dateLabel: shortLabel,
          revenueMinor: bucket.revenue,
          salesCount: bucket.count,
        );
      }).toList();

      return DashboardStatsModel(
        totalProducts: totalProducts,
        totalStockItems: totalStockItems,
        todaySalesCount: todaySalesCount,
        todayRevenueMinor: todayRevenueMinor,
        totalRevenueMinor: totalRevenueMinor,
        lowStockProducts: lowStockRows.map(ProductModel.fromMap).toList(),
        outOfStockProducts: outOfStockRows.map(ProductModel.fromMap).toList(),
        recentSales: recentSales,
        topSellingProducts: topSelling,
        last7DaysSales: last7Days,
      );
    } catch (error) {
      throw LocalDatabaseException(
        'Failed to compute dashboard metrics.',
        cause: error,
      );
    }
  }
}
