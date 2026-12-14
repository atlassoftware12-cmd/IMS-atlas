import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/inventory/bloc/inventory_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_state.dart';
import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:atlasims/features/inventory/widgets/stock_adjustment_dialog.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Inventory control page: stock overview, low/out-of-stock alerts, and audit log.
class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  @override
  void initState() {
    super.initState();
    context.read<InventoryBloc>().add(const LoadInventoryEvent());
  }

  Future<void> _openAdjustDialog(
    ProductModel product, {
    StockAdjustmentType initialType = StockAdjustmentType.restock,
  }) async {
    if (product.id == null) return;
    final input = await showStockAdjustmentDialog(
      context,
      product: product,
      initialType: initialType,
    );
    if (input != null && mounted) {
      context.read<InventoryBloc>().add(
        AdjustStockEvent(
          productId: product.id!,
          adjustmentType: input.type,
          quantity: input.quantity,
          reason: input.reason,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final alertCount = context.select<InventoryBloc, int>(
      (b) =>
          b.state.lowStockProducts.length + b.state.outOfStockProducts.length,
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: ModuleAppBar(
          title: 'Inventory',
          subtitle: 'Stock on hand, restocks and every movement',
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () =>
                  context.read<InventoryBloc>().add(const LoadInventoryEvent()),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(44),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: pagePadding(context).left - AppSpace.md,
                ),
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: [
                    const Tab(height: 44, text: 'Stock levels'),
                    Tab(
                      height: 44,
                      text: alertCount == 0
                          ? 'Needs restock'
                          : 'Needs restock · $alertCount',
                    ),
                    const Tab(height: 44, text: 'History'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: BlocConsumer<InventoryBloc, InventoryState>(
          listener: (context, state) {
            if (state.actionMessage != null) {
              context.showSuccessSnackBar(state.actionMessage!);
              context.read<ProductBloc>().add(const LoadProductsEvent());
              context.read<DashboardBloc>().add(const LoadDashboardEvent());
              context.read<InventoryBloc>().add(
                const ClearInventoryFeedbackEvent(),
              );
            } else if (state.errorMessage != null) {
              context.showErrorSnackBar(state.errorMessage!);
              context.read<InventoryBloc>().add(
                const ClearInventoryFeedbackEvent(),
              );
            }
          },
          builder: (context, state) {
            if (state.status == InventoryStatus.loading &&
                state.products.isEmpty) {
              return const LoadingWidget(message: 'Loading inventory...');
            }
            if (state.status == InventoryStatus.error &&
                state.products.isEmpty) {
              return ErrorStateWidget(
                message: state.errorMessage ?? 'Unable to load inventory.',
                onRetry: () => context.read<InventoryBloc>().add(
                  const LoadInventoryEvent(),
                ),
              );
            }

            Widget framed(Widget child) {
              final pad = pagePadding(context, top: AppSpace.lg);
              return Padding(
                padding: pad.copyWith(bottom: AppSpace.lg),
                child: PageBody(child: child),
              );
            }

            return TabBarView(
              children: [
                framed(_buildStockTab(context, state)),
                framed(_buildAlertsTab(context, state)),
                framed(_buildMovementsTab(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  bool get _wide => MediaQuery.sizeOf(context).width >= 900;

  Widget _productCell(ProductModel product, {String? extra}) {
    final theme = Theme.of(context);
    final meta = [product.categoryName ?? 'Uncategorised', ?extra].join(' · ');
    return Row(
      children: [
        InitialsAvatar(label: product.name, colorKey: product.categoryName),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStockTab(BuildContext context, InventoryState state) {
    if (state.products.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.inventory_2_outlined,
        title: 'Nothing to track yet',
        subtitle: 'Add products first, then manage their stock here.',
      );
    }
    final theme = Theme.of(context);
    final palette = context.palette;
    final wide = _wide;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            style: theme.textTheme.bodySmall,
            children: [
              TextSpan(
                text: '${state.totalStockUnits}',
                style: AppTypography.tabular(theme.textTheme.titleSmall),
              ),
              const TextSpan(text: ' units across '),
              TextSpan(
                text: '${state.products.length}',
                style: AppTypography.tabular(theme.textTheme.titleSmall),
              ),
              const TextSpan(text: ' products'),
              if (state.lowStockProducts.isNotEmpty) ...[
                const TextSpan(text: '  ·  '),
                TextSpan(
                  text: '${state.lowStockProducts.length} low',
                  style: TextStyle(color: palette.warning),
                ),
              ],
              if (state.outOfStockProducts.isNotEmpty) ...[
                const TextSpan(text: '  ·  '),
                TextSpan(
                  text: '${state.outOfStockProducts.length} out',
                  style: TextStyle(color: palette.danger),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Expanded(
          child: TableCard(
            header: wide
                ? const Row(
                    children: [
                      SizedBox(width: 48),
                      Expanded(child: TableHeaderText('Product')),
                      SizedBox(width: 120, child: TableHeaderText('Minimum')),
                      SizedBox(width: 140, child: TableHeaderText('On hand')),
                      SizedBox(width: 96),
                    ],
                  )
                : null,
            itemCount: state.products.length,
            itemBuilder: (context, index) {
              final product = state.products[index];
              return InkWell(
                onTap: () {
                  if (product.id != null) {
                    context.read<InventoryBloc>().add(
                      FilterMovementsByProductEvent(product.id),
                    );
                    DefaultTabController.of(context).animateTo(2);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.sm + 2,
                    AppSpace.lg,
                    AppSpace.sm + 2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _productCell(
                          product,
                          extra: wide ? null : 'min ${product.minStockLevel}',
                        ),
                      ),
                      if (wide)
                        SizedBox(
                          width: 120,
                          child: Text(
                            '${product.minStockLevel} ${product.unit}',
                            style: AppTypography.tabular(
                              theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                      SizedBox(
                        width: wide ? 140 : 96,
                        child: Align(
                          alignment: wide
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: StockLevel(product: product, compact: !wide),
                        ),
                      ),
                      SizedBox(
                        width: wide ? 96 : 44,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: wide
                              ? TextButton(
                                  onPressed: () => _openAdjustDialog(product),
                                  child: const Text('Adjust'),
                                )
                              : IconButton(
                                  tooltip: 'Adjust stock',
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 20,
                                  ),
                                  onPressed: () => _openAdjustDialog(product),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsTab(BuildContext context, InventoryState state) {
    final items = [...state.outOfStockProducts, ...state.lowStockProducts];

    if (items.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.check_circle_outline_rounded,
        title: 'Everything is stocked',
        subtitle: 'No product is below its minimum level.',
      );
    }

    return TableCard(
      header: _wide
          ? const Row(
              children: [
                SizedBox(width: 48),
                Expanded(child: TableHeaderText('Product')),
                SizedBox(width: 140, child: TableHeaderText('On hand')),
                SizedBox(width: 120, child: TableHeaderText('Minimum')),
                SizedBox(width: 110),
              ],
            )
          : null,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final p = items[index];
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.sm + 2,
            AppSpace.lg,
            AppSpace.sm + 2,
          ),
          child: Row(
            children: [
              Expanded(
                child: _productCell(
                  p,
                  extra: _wide ? null : 'min ${p.minStockLevel}',
                ),
              ),
              SizedBox(
                width: _wide ? 140 : 96,
                child: StockLevel(product: p, compact: !_wide),
              ),
              if (_wide)
                SizedBox(
                  width: 120,
                  child: Text(
                    '${p.minStockLevel} ${p.unit}',
                    style: AppTypography.tabular(theme.textTheme.bodySmall),
                  ),
                ),
              SizedBox(
                width: 110,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () => _openAdjustDialog(p),
                    child: const Text('Restock'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _typeLabel(String raw) {
    final words = raw.toLowerCase().split('_');
    final text = words.join(' ');
    return text.isEmpty ? raw : text[0].toUpperCase() + text.substring(1);
  }

  Widget _buildMovementsTab(BuildContext context, InventoryState state) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final selected = state.products.any((p) => p.id == state.selectedProductId)
        ? state.selectedProductId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DropdownButtonFormField<int?>(
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.filter_list_rounded, size: 18),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All products'),
                ),
                for (final p in state.products)
                  DropdownMenuItem<int?>(
                    value: p.id,
                    child: Text(p.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (productId) {
                context.read<InventoryBloc>().add(
                  FilterMovementsByProductEvent(productId),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Expanded(
          child: state.movements.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.history_rounded,
                  title: 'No movements yet',
                  subtitle:
                      'Sales, restocks and adjustments will be listed here.',
                )
              : TableCard(
                  itemCount: state.movements.length,
                  itemBuilder: (context, index) {
                    final m = state.movements[index];
                    final delta = m.quantityChanged;
                    final ts =
                        DateTime.tryParse(m.createdAt)?.formattedDateTime ??
                        m.createdAt;
                    final detail = [
                      _typeLabel(m.transactionType),
                      if (m.reason.isNotEmpty &&
                          m.reason.toLowerCase() !=
                              _typeLabel(m.transactionType).toLowerCase())
                        m.reason,
                      ?m.referenceId,
                    ].join(' · ');

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg,
                        vertical: AppSpace.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.productName ?? 'Product #${m.productId}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  detail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpace.md),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                delta > 0 ? '+$delta' : '$delta',
                                style: AppTypography.tabular(
                                  theme.textTheme.titleSmall?.copyWith(
                                    color: delta > 0
                                        ? palette.positive
                                        : palette.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${m.previousQuantity} → ${m.newQuantity} · $ts',
                                style: AppTypography.tabular(
                                  theme.textTheme.labelSmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
