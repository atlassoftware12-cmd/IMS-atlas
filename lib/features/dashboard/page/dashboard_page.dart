import 'dart:math' as math;

import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_state.dart';
import 'package:atlasims/features/dashboard/model/dashboard_stats_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Executive & store-operations dashboard powered by real SQLite metrics.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(const LoadDashboardEvent());
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state.settings;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;

    return Scaffold(
      appBar: ModuleAppBar(
        title: '$storeName • Dashboard',
        actions: [
          IconButton(
            tooltip: 'Refresh metrics',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                context.read<DashboardBloc>().add(const LoadDashboardEvent()),
          ),
        ],
      ),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state.status == DashboardStatus.loading && state.stats == null) {
            return const LoadingWidget(message: 'Loading store metrics...');
          }
          if (state.status == DashboardStatus.error && state.stats == null) {
            return ErrorStateWidget(
              message: state.errorMessage ?? 'Unable to load dashboard.',
              onRetry: () =>
                  context.read<DashboardBloc>().add(const LoadDashboardEvent()),
            );
          }

          final stats = state.stats;
          if (stats == null) {
            return const LoadingWidget();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<DashboardBloc>().add(const LoadDashboardEvent());
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.pos),
                      icon: const Icon(Icons.point_of_sale),
                      label: const Text('Open POS Billing'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.productNew),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Product'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.barcode),
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Barcode Studio'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 900
                        ? 3
                        : constraints.maxWidth >= 560
                            ? 2
                            : 1;
                    final cards = [
                      _KpiCard(
                        title: 'Total Products',
                        value: '${stats.totalProducts}',
                        icon: Icons.inventory_2_outlined,
                        color: AppColors.primary,
                      ),
                      _KpiCard(
                        title: 'Total Stock Items',
                        value: '${stats.totalStockItems}',
                        icon: Icons.warehouse_outlined,
                        color: AppColors.info,
                      ),
                      _KpiCard(
                        title: "Today's Sales (${stats.todaySalesCount})",
                        value: MoneyUtils.format(
                          stats.todayRevenueMinor,
                          currencySymbol: currencySymbol,
                        ),
                        icon: Icons.today_outlined,
                        color: AppColors.secondary,
                      ),
                      _KpiCard(
                        title: 'Total Revenue',
                        value: MoneyUtils.format(
                          stats.totalRevenueMinor,
                          currencySymbol: currencySymbol,
                        ),
                        icon: Icons.payments_outlined,
                        color: AppColors.success,
                      ),
                      _KpiCard(
                        title: 'Low Stock Products',
                        value: '${stats.lowStockProducts.length}',
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.warning,
                      ),
                      _KpiCard(
                        title: 'Out-of-Stock Products',
                        value: '${stats.outOfStockProducts.length}',
                        icon: Icons.error_outline,
                        color: AppColors.danger,
                      ),
                    ];

                    final itemWidth =
                        (constraints.maxWidth - (12 * (columns - 1))) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final card in cards)
                          SizedBox(width: itemWidth, child: card),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                _SevenDaySalesChartCard(
                  points: stats.last7DaysSales,
                  currencySymbol: currencySymbol,
                ),
                const SizedBox(height: 16),
                _TopSellingCard(
                  products: stats.topSellingProducts,
                  currencySymbol: currencySymbol,
                ),
                const SizedBox(height: 16),
                _StockAlertsCard(stats: stats),
                const SizedBox(height: 16),
                _RecentSalesCard(
                  sales: stats.recentSales,
                  currencySymbol: currencySymbol,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: AppTypography.tabular(theme.textTheme.titleLarge),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SevenDaySalesChartCard extends StatelessWidget {
  const _SevenDaySalesChartCard({
    required this.points,
    required this.currencySymbol,
  });

  final List<DailySalesPoint> points;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxRevenue = points.fold<int>(
      1,
      (maxVal, p) => math.max(maxVal, p.revenueMinor),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 7 Days Revenue',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final point in points)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              point.revenueMinor == 0
                                  ? '0'
                                  : MoneyUtils.format(
                                      point.revenueMinor,
                                      currencySymbol: '',
                                    ).trim(),
                              style: theme.textTheme.labelSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Flexible(
                              child: FractionallySizedBox(
                                heightFactor: point.revenueMinor == 0
                                    ? 0.04
                                    : (point.revenueMinor / maxRevenue)
                                        .clamp(0.08, 1.0),
                                child: Container(
                                  width: 24,
                                  decoration: BoxDecoration(
                                    color: point.revenueMinor == 0
                                        ? theme.colorScheme.outline
                                        : theme.colorScheme.secondary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              point.dateLabel,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopSellingCard extends StatelessWidget {
  const _TopSellingCard({
    required this.products,
    required this.currencySymbol,
  });

  final List<TopSellingProduct> products;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxQty = products.fold<int>(
      1,
      (maxVal, p) => math.max(maxVal, p.quantitySold),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Top Selling Products', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (products.isEmpty)
              Text(
                'No sales data recorded yet.',
                style: theme.textTheme.bodyMedium,
              )
            else
              for (final item in products) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${item.quantitySold} sold • ${MoneyUtils.format(item.revenueMinor, currencySymbol: currencySymbol)}',
                      style: AppTypography.tabular(theme.textTheme.labelLarge),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: (item.quantitySold / maxQty).clamp(0.0, 1.0),
                  borderRadius: BorderRadius.circular(4),
                  minHeight: 7,
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _StockAlertsCard extends StatelessWidget {
  const _StockAlertsCard({required this.stats});

  final DashboardStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final alerts = [...stats.outOfStockProducts, ...stats.lowStockProducts]
        .take(5)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Low & Out-of-Stock Alerts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => context.go(AppRoutes.inventory),
                  child: const Text('Manage Stock'),
                ),
              ],
            ),
            if (alerts.isEmpty)
              const Text('All products are adequately stocked.')
            else
              for (final p in alerts)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    p.isOutOfStock
                        ? Icons.error_outline
                        : Icons.warning_amber_rounded,
                    color:
                        p.isOutOfStock ? AppColors.danger : AppColors.warning,
                  ),
                  title: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    '${p.stockQuantity} ${p.unit} (Min: ${p.minStockLevel})',
                    style: AppTypography.tabular(
                      Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _RecentSalesCard extends StatelessWidget {
  const _RecentSalesCard({
    required this.sales,
    required this.currencySymbol,
  });

  final List<SaleModel> sales;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent Sales',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => context.go(AppRoutes.sales),
                  child: const Text('View All'),
                ),
              ],
            ),
            if (sales.isEmpty)
              const Text('No completed invoices yet.')
            else
              for (final sale in sales)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(sale.invoiceNumber),
                  subtitle: Text(
                    '${sale.totalItems} items • '
                    '${DateTime.tryParse(sale.createdAt)?.formattedDateTime ?? sale.createdAt}',
                  ),
                  trailing: Text(
                    MoneyUtils.format(
                      sale.grandTotalMinor,
                      currencySymbol: currencySymbol,
                    ),
                    style: AppTypography.tabular(
                      Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
