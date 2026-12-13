import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_local_data_source.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_repository.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/pos/repositories/pos_repository.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/sales/repositories/sales_local_data_source.dart';
import 'package:atlasims/features/sales/repositories/sales_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;
  late ProductLocalDataSource productDataSource;
  late PosRepository posRepository;
  late SalesRepository salesRepository;
  late DashboardRepository dashboardRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await dbService.init();
    productDataSource = ProductLocalDataSourceImpl(dbService);
    posRepository = PosRepositoryImpl(PosLocalDataSourceImpl(dbService));
    salesRepository = SalesRepositoryImpl(SalesLocalDataSourceImpl(dbService));
    dashboardRepository =
        DashboardRepositoryImpl(DashboardLocalDataSourceImpl(dbService));
  });

  tearDown(() async {
    await dbService.close();
  });

  test('computes real dashboard KPIs and queries historical sales accurately',
      () async {
    final now = DateTime.now().toIso8601String();
    final coke = await productDataSource.createProduct(
      ProductModel(
        name: 'Coke 500ml',
        sellingPriceMinor: 10000,
        stockQuantity: 10,
        minStockLevel: 5,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final waiWai = await productDataSource.createProduct(
      ProductModel(
        name: 'Wai Wai',
        sellingPriceMinor: 2500,
        stockQuantity: 4, // low stock (<= 5)
        minStockLevel: 5,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await productDataSource.createProduct(
      ProductModel(
        name: 'Sugar 1kg',
        sellingPriceMinor: 9000,
        stockQuantity: 0, // out of stock
        minStockLevel: 5,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Execute two POS checkouts (Cash & QR)
    final sale1 = (await posRepository.checkout(
      CheckoutRequest(
        items: [
          CartItemModel(product: coke, quantity: 2), // 20000
          CartItemModel(product: waiWai, quantity: 1), // 2500
        ],
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 22500,
        paymentMethod: PaymentMethod.cash,
        allowNegativeStock: false,
      ),
    ))
        .getOrElse(() => throw StateError('expected sale1'));

    await posRepository.checkout(
      CheckoutRequest(
        items: [CartItemModel(product: coke, quantity: 1)], // 10000
        discountMinor: 0,
        taxRateBps: 0,
        paidMinor: 10000,
        paymentMethod: PaymentMethod.qr,
        allowNegativeStock: false,
      ),
    );

    // Dashboard metrics check
    final stats = (await dashboardRepository.getDashboardStats())
        .getOrElse(() => throw StateError('expected stats'));

    expect(stats.totalProducts, 3);
    // Initial stock: 10 + 4 + 0 = 14; sold 2 + 1 + 1 = 4 -> 10 remaining
    expect(stats.totalStockItems, 10);
    expect(stats.todaySalesCount, 2);
    expect(stats.todayRevenueMinor, 32500);
    expect(stats.totalRevenueMinor, 32500);
    expect(stats.lowStockProducts.map((p) => p.name), ['Wai Wai']);
    expect(stats.outOfStockProducts.map((p) => p.name), ['Sugar 1kg']);
    expect(stats.recentSales.length, 2);
    expect(stats.topSellingProducts.first.productName, 'Coke 500ml');
    expect(stats.topSellingProducts.first.quantitySold, 3);
    expect(stats.last7DaysSales.length, 7);

    // Sales repository filter & search checks
    final qrSales = (await salesRepository.getSales(paymentMethod: PaymentMethod.qr))
        .getOrElse(() => []);
    expect(qrSales.length, 1);
    expect(qrSales.first.grandTotalMinor, 10000);

    final searched = (await salesRepository.getSales(searchQuery: sale1.invoiceNumber))
        .getOrElse(() => []);
    expect(searched.length, 1);
    expect(searched.first.items.length, 2);
  });
}
