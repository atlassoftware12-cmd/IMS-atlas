import 'dart:math' as math;

import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_state.dart';
import 'package:atlasims/features/dashboard/model/dashboard_stats_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Store overview: today's numbers, the week's trend, and what needs action.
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

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _reload() =>
      context.read<DashboardBloc>().add(const LoadDashboardEvent());

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.select<SettingsBloc, String>(
      (b) =>
          b.state.settings?.currencySymbol ??
          AppConstants.defaultCurrencySymbol,
    );
    final isPhone = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Dashboard',
        subtitle:
            '${_greeting()} · ${DateFormat('EEEE, d MMMM').format(DateTime.now())}',
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
          if (!isPhone) ...[
            const SizedBox(width: AppSpace.sm),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.productNew),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add product'),
            ),
          ],
          const SizedBox(width: AppSpace.sm),
          FilledButton.icon(
            onPressed: () => context.go(AppRoutes.pos),
            icon: const Icon(Icons.point_of_sale_rounded, size: 18),
            label: const Text('New sale'),
          ),
        ],
      ),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          final stats = state.stats;
          if (stats == null) {
            if (state.status == DashboardStatus.error) {
              return ErrorStateWidget(
                message: state.errorMessage ?? 'Unable to load dashboard.',
                onRetry: _reload,
              );
            }
            return const LoadingWidget(message: 'Loading store metrics...');
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: pagePadding(context),
              children: [
                PageBody(
                  child: _DashboardContent(
                    stats: stats,
                    currencySymbol: currencySymbol,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.stats, required this.currencySymbol});

  final DashboardStatsModel stats;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 920;
        const gap = SizedBox(height: AppSpace.lg, width: AppSpace.lg);

        final chart = _WeekChart(
          points: stats.last7DaysSales,
          currencySymbol: currencySymbol,
        );
        final alerts = _StockAlerts(stats: stats);
        final top = _TopSelling(
          products: stats.topSellingProducts,
          currencySymbol: currencySymbol,
        );
        final recent = _RecentSales(
          sales: stats.recentSales,
          currencySymbol: currencySymbol,
        );

        Widget enter(int i, Widget child) =>
            FadeSlideIn(delay: Motion.step * (i * 2 + 4), child: child);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MetricsStrip(stats: stats, currencySymbol: currencySymbol),
            gap,
            if (wide)
              enter(
                0,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: chart),
                      gap,
                      Expanded(flex: 2, child: alerts),
                    ],
                  ),
                ),
              )
            else ...[
              enter(0, chart),
              gap,
              enter(1, alerts),
            ],
            gap,
            if (wide)
              enter(
                1,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: top),
                      gap,
                      Expanded(child: recent),
                    ],
                  ),
                ),
              )
            else ...[
              enter(2, top),
              gap,
              enter(3, recent),
            ],
          ],
        );
      },
    );
  }
}

/// Four headline numbers as colourful cards; today's sales leads on the
/// brand gradient. Numbers count up when the dashboard loads.
class _MetricsStrip extends StatelessWidget {
  const _MetricsStrip({required this.stats, required this.currencySymbol});

  final DashboardStatsModel stats;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final weekRevenue = stats.last7DaysSales.fold<int>(
      0,
      (s, d) => s + d.revenueMinor,
    );
    final weekCount = stats.last7DaysSales.fold<int>(
      0,
      (s, d) => s + d.salesCount,
    );
    final low = stats.lowStockProducts.length;
    final out = stats.outOfStockProducts.length;
    final attention = low + out;

    String plural(int n, String one) => '$n $one${n == 1 ? '' : 's'}';
    String money(num v) =>
        MoneyUtils.format(v.round(), currencySymbol: currencySymbol);
    String count(num v) => '${v.round()}';

    final tiles = [
      StatCard(
        highlight: true,
        label: "Today's sales",
        value: stats.todayRevenueMinor,
        format: money,
        icon: Icons.trending_up_rounded,
        color: p.brand,
        footnote: plural(stats.todaySalesCount, 'sale'),
        onTap: () => context.go(AppRoutes.sales),
      ),
      StatCard(
        label: 'Last 7 days',
        value: weekRevenue,
        format: money,
        icon: Icons.calendar_month_rounded,
        color: p.info,
        footnote: plural(weekCount, 'sale'),
        onTap: () => context.go(AppRoutes.sales),
      ),
      StatCard(
        label: 'Products',
        value: stats.totalProducts,
        format: count,
        icon: Icons.inventory_2_rounded,
        color: AppColors.swatches[5],
        footnote: '${stats.totalStockItems} units in stock',
        onTap: () => context.go(AppRoutes.products),
      ),
      StatCard(
        label: 'Needs attention',
        value: attention,
        format: count,
        icon: attention == 0
            ? Icons.verified_rounded
            : Icons.warning_amber_rounded,
        color: attention == 0 ? p.positive : (out > 0 ? p.danger : p.warning),
        footnote: attention == 0 ? 'All stocked' : '$low low · $out out',
        footnoteColor: attention == 0
            ? p.positive
            : (out > 0 ? p.danger : p.warning),
        onTap: () => context.go(AppRoutes.inventory),
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 720 ? 4 : 2;
        const gap = AppSpace.lg;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < tiles.length; i++)
              SizedBox(
                width: w,
                child: FadeSlideIn(
                  delay: Motion.stagger(i),
                  offset: const Offset(0, 18),
                  scale: 0.96,
                  child: tiles[i],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WeekChart extends StatefulWidget {
  const _WeekChart({required this.points, required this.currencySymbol});

  final List<DailySalesPoint> points;
  final String currencySymbol;

  @override
  State<_WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends State<_WeekChart> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final points = widget.points;
    final maxRevenue = points.fold<int>(
      1,
      (m, d) => math.max(m, d.revenueMinor),
    );
    final focus = _hover ?? (points.isEmpty ? null : points.length - 1);
    final focused = focus == null ? null : points[focus];
    final now = DateTime.now();

    String weekday(int i) {
      final day = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: points.length - 1 - i));
      return i == points.length - 1 ? 'Today' : DateFormat('EEE').format(day);
    }

    return SectionCard(
      title: 'Revenue',
      subtitle: 'Last 7 days',
      icon: Icons.insights_rounded,
      trailing: focused == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(right: AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    MoneyUtils.format(
                      focused.revenueMinor,
                      currencySymbol: widget.currencySymbol,
                    ),
                    style: AppTypography.tabular(
                      theme.textTheme.titleMedium?.copyWith(color: p.brand),
                    ),
                  ),
                  Text(
                    '${weekday(focus!)} · ${focused.salesCount} '
                    'sale${focused.salesCount == 1 ? '' : 's'}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
      child: SizedBox(
        height: 180,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < points.length; i++)
              Expanded(
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hover = i),
                  onExit: (_) => setState(() => _hover = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => setState(() => _hover = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(
                                  begin: 0,
                                  end: points[i].revenueMinor == 0
                                      ? 0.02
                                      : (points[i].revenueMinor / maxRevenue)
                                            .clamp(0.04, 1.0),
                                ),
                                duration: Motion.of(
                                  context,
                                  Motion.slow + Motion.step * (i * 2),
                                ),
                                curve: Curves.easeOutBack,
                                builder: (context, h, child) =>
                                    FractionallySizedBox(
                                      heightFactor: h.clamp(0.0, 1.0),
                                      child: child,
                                    ),
                                child: AnimatedContainer(
                                  duration: Motion.of(context, Motion.fast),
                                  constraints: const BoxConstraints(
                                    maxWidth: 44,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: i == focus
                                        ? const LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              Color(0xFF4F46E5),
                                              Color(0xFFA855F7),
                                            ],
                                          )
                                        : null,
                                    color: i == focus
                                        ? null
                                        : p.brand.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: i == focus
                                        ? [
                                            BoxShadow(
                                              color: p.brand.withValues(
                                                alpha: 0.35,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              weekday(i),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: i == focus ? p.brand : p.textTertiary,
                                fontWeight: i == focus
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StockAlerts extends StatelessWidget {
  const _StockAlerts({required this.stats});

  final DashboardStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alerts = <ProductModel>[
      ...stats.outOfStockProducts,
      ...stats.lowStockProducts,
    ].take(6).toList();

    final p = context.palette;
    return SectionCard(
      title: 'Stock alerts',
      icon: Icons.notifications_active_rounded,
      iconColor: alerts.isEmpty ? p.positive : p.warning,
      subtitle: alerts.isEmpty
          ? 'Everything is above its minimum'
          : 'Below minimum level',
      trailing: TextButton(
        onPressed: () => context.go(AppRoutes.inventory),
        child: const Text('Inventory'),
      ),
      bodyPadding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: alerts.isEmpty
          ? const _EmptyNote(
              icon: Icons.check_circle_outline_rounded,
              text: 'No products need restocking.',
            )
          : Column(
              children: [
                for (final product in alerts)
                  _Row(
                    onTap: () =>
                        context.push(AppRoutes.productDetail(product.id!)),
                    leading: Expanded(
                      child: Row(
                        children: [
                          InitialsAvatar(
                            label: product.name,
                            colorKey: product.categoryName,
                            size: 32,
                          ),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: StockLevel(product: product),
                  ),
              ],
            ),
    );
  }
}

class _TopSelling extends StatelessWidget {
  const _TopSelling({required this.products, required this.currencySymbol});

  final List<TopSellingProduct> products;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final maxQty = products.fold<int>(1, (m, e) => math.max(m, e.quantitySold));

    return SectionCard(
      title: 'Top products',
      subtitle: 'By units sold',
      icon: Icons.local_fire_department_rounded,
      iconColor: AppColors.swatches[7],
      bodyPadding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: products.isEmpty
          ? const _EmptyNote(
              icon: Icons.bar_chart_rounded,
              text: 'Sales will show up here.',
            )
          : Column(
              children: [
                for (final (rank, item) in products.indexed)
                  _Row(
                    leading: Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: 0,
                              end: item.quantitySold / maxQty,
                            ),
                            duration: Motion.of(
                              context,
                              Motion.slow * 2 + Motion.step * (rank * 2),
                            ),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: v,
                                minHeight: 6,
                                color: AppColors
                                    .swatches[rank % AppColors.swatches.length],
                                backgroundColor: p.subtle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: SizedBox(
                      width: 120,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            MoneyUtils.format(
                              item.revenueMinor,
                              currencySymbol: currencySymbol,
                            ),
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            '${item.quantitySold} sold',
                            style: AppTypography.tabular(
                              theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RecentSales extends StatelessWidget {
  const _RecentSales({required this.sales, required this.currencySymbol});

  final List<SaleModel> sales;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();

    String when(String iso) {
      final d = DateTime.tryParse(iso);
      if (d == null) return iso;
      final sameDay =
          d.year == today.year && d.month == today.month && d.day == today.day;
      return sameDay
          ? DateFormat('h:mm a').format(d)
          : DateFormat('d MMM, h:mm a').format(d);
    }

    return SectionCard(
      title: 'Recent sales',
      subtitle: 'Latest invoices',
      icon: Icons.receipt_long_rounded,
      iconColor: context.palette.positive,
      trailing: TextButton(
        onPressed: () => context.go(AppRoutes.sales),
        child: const Text('View all'),
      ),
      bodyPadding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: sales.isEmpty
          ? const _EmptyNote(
              icon: Icons.receipt_long_outlined,
              text: 'No sales yet. Start one from Point of Sale.',
            )
          : Column(
              children: [
                for (final sale in sales)
                  _Row(
                    leading: Expanded(
                      child: Row(
                        children: [
                          InitialsAvatar(
                            label: sale.customerName ?? 'Walk in',
                            size: 34,
                            circle: true,
                          ),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sale.customerName ?? 'Walk-in customer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${when(sale.createdAt)} · '
                                  '${sale.totalItems} item${sale.totalItems == 1 ? '' : 's'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PaymentPill(sale.paymentMethod),
                        const SizedBox(width: AppSpace.md),
                        Text(
                          MoneyUtils.format(
                            sale.grandTotalMinor,
                            currencySymbol: currencySymbol,
                          ),
                          style: AppTypography.tabular(
                            theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// A list row inside a [SectionCard]: aligned with the card's padding and
/// highlighted on hover when tappable.
class _Row extends StatelessWidget {
  const _Row({required this.leading, required this.trailing, this.onTap});

  final Widget leading;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.xl - 4,
          vertical: 10,
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: AppSpace.lg),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl - 4,
        AppSpace.sm,
        AppSpace.xl - 4,
        AppSpace.lg,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.textTertiary),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
