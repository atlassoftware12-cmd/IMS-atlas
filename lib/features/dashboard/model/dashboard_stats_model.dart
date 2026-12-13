import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

class TopSellingProduct extends Equatable {
  const TopSellingProduct({
    required this.productName,
    required this.quantitySold,
    required this.revenueMinor,
  });

  final String productName;
  final int quantitySold;
  final int revenueMinor;

  @override
  List<Object?> get props => [productName, quantitySold, revenueMinor];
}

class DailySalesPoint extends Equatable {
  const DailySalesPoint({
    required this.dateLabel,
    required this.revenueMinor,
    required this.salesCount,
  });

  final String dateLabel;
  final int revenueMinor;
  final int salesCount;

  @override
  List<Object?> get props => [dateLabel, revenueMinor, salesCount];
}

/// Real-time dashboard metrics computed strictly from SQLite records.
class DashboardStatsModel extends Equatable {
  const DashboardStatsModel({
    required this.totalProducts,
    required this.totalStockItems,
    required this.todaySalesCount,
    required this.todayRevenueMinor,
    required this.totalRevenueMinor,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.recentSales,
    required this.topSellingProducts,
    required this.last7DaysSales,
  });

  final int totalProducts;
  final int totalStockItems;
  final int todaySalesCount;
  final int todayRevenueMinor;
  final int totalRevenueMinor;
  final List<ProductModel> lowStockProducts;
  final List<ProductModel> outOfStockProducts;
  final List<SaleModel> recentSales;
  final List<TopSellingProduct> topSellingProducts;
  final List<DailySalesPoint> last7DaysSales;

  @override
  List<Object?> get props => [
        totalProducts,
        totalStockItems,
        todaySalesCount,
        todayRevenueMinor,
        totalRevenueMinor,
        lowStockProducts,
        outOfStockProducts,
        recentSales,
        topSellingProducts,
        last7DaysSales,
      ];
}
