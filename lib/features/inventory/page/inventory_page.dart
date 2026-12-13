import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: ModuleAppBar(
          title: 'Inventory',
          actions: [
            IconButton(
              tooltip: 'Refresh inventory',
              icon: const Icon(Icons.refresh),
              onPressed: () =>
                  context.read<InventoryBloc>().add(const LoadInventoryEvent()),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Alerts'),
              Tab(text: 'Movements'),
            ],
          ),
        ),
        body: BlocConsumer<InventoryBloc, InventoryState>(
          listener: (context, state) {
            if (state.actionMessage != null) {
              context.showSuccessSnackBar(state.actionMessage!);
              context.read<ProductBloc>().add(const LoadProductsEvent());
              context.read<DashboardBloc>().add(const LoadDashboardEvent());
              context
                  .read<InventoryBloc>()
                  .add(const ClearInventoryFeedbackEvent());
            } else if (state.errorMessage != null) {
              context.showErrorSnackBar(state.errorMessage!);
              context
                  .read<InventoryBloc>()
                  .add(const ClearInventoryFeedbackEvent());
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
                onRetry: () => context
                    .read<InventoryBloc>()
                    .add(const LoadInventoryEvent()),
              );
            }

            return TabBarView(
              children: [
                _buildOverviewTab(context, state),
                _buildAlertsTab(context, state),
                _buildMovementsTab(context, state),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, InventoryState state) {
    if (state.products.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.warehouse_outlined,
        title: 'No inventory items',
        subtitle: 'Add products first to manage stock levels.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MetricChip(
              label: 'Total Units',
              value: '${state.totalStockUnits}',
              color: AppColors.info,
            ),
            _MetricChip(
              label: 'Low Stock',
              value: '${state.lowStockProducts.length}',
              color: AppColors.warning,
            ),
            _MetricChip(
              label: 'Out of Stock',
              value: '${state.outOfStockProducts.length}',
              color: AppColors.danger,
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final product in state.products) ...[
          Card(
            child: ListTile(
              title: Text(product.name),
              subtitle: Text(
                'Min: ${product.minStockLevel} ${product.unit} • '
                '${product.categoryName ?? 'General'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${product.stockQuantity} ${product.unit}',
                    style: AppTypography.tabular(
                      Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: product.isOutOfStock
                                ? AppColors.danger
                                : product.isLowStock
                                    ? AppColors.warning
                                    : AppColors.success,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () => _openAdjustDialog(product),
                    child: const Text('Adjust'),
                  ),
                ],
              ),
              onTap: () {
                if (product.id != null) {
                  context
                      .read<InventoryBloc>()
                      .add(FilterMovementsByProductEvent(product.id));
                  DefaultTabController.of(context).animateTo(2);
                }
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildAlertsTab(BuildContext context, InventoryState state) {
    final out = state.outOfStockProducts;
    final low = state.lowStockProducts;

    if (out.isEmpty && low.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.verified_outlined,
        title: 'All stock levels healthy',
        subtitle: 'No products are currently low or out of stock.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (out.isNotEmpty) ...[
          Text(
            'Out of Stock (${out.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppColors.danger),
          ),
          const SizedBox(height: 8),
          for (final p in out) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.error_outline, color: AppColors.danger),
                title: Text(p.name),
                subtitle: Text('0 ${p.unit} remaining (Min: ${p.minStockLevel})'),
                trailing: FilledButton(
                  onPressed: () => _openAdjustDialog(p),
                  child: const Text('Restock'),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
        ],
        if (low.isNotEmpty) ...[
          Text(
            'Low Stock (${low.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppColors.warning),
          ),
          const SizedBox(height: 8),
          for (final p in low) ...[
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                ),
                title: Text(p.name),
                subtitle: Text(
                  '${p.stockQuantity} ${p.unit} remaining (Min: ${p.minStockLevel})',
                ),
                trailing: FilledButton.tonal(
                  onPressed: () => _openAdjustDialog(p),
                  child: const Text('Restock'),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildMovementsTab(BuildContext context, InventoryState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: DropdownButtonFormField<int?>(
            initialValue: state.products.any((p) => p.id == state.selectedProductId)
                ? state.selectedProductId
                : null,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filter by Product',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All Products'),
              ),
              for (final p in state.products)
                DropdownMenuItem<int?>(
                  value: p.id,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (productId) {
              context
                  .read<InventoryBloc>()
                  .add(FilterMovementsByProductEvent(productId));
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: state.movements.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.history,
                  title: 'No stock movements recorded',
                  subtitle:
                      'Restocks, POS sales, and adjustments will appear here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.movements.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final m = state.movements[index];
                    final delta = m.quantityChanged;
                    final deltaColor = delta > 0
                        ? AppColors.success
                        : delta < 0
                            ? AppColors.danger
                            : AppColors.info;
                    final deltaText = delta > 0 ? '+$delta' : '$delta';
                    final ts =
                        DateTime.tryParse(m.createdAt)?.formattedDateTime ??
                            m.createdAt;

                    return Card(
                      child: ListTile(
                        title: Text(m.productName ?? 'Product #${m.productId}'),
                        subtitle: Text(
                          '${m.transactionType} • ${m.reason}'
                          '${m.referenceId != null ? ' (${m.referenceId})' : ''}\n'
                          '${m.previousQuantity} → ${m.newQuantity} • $ts',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          deltaText,
                          style: AppTypography.tabular(
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: deltaColor,
                                ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.tabular(
              Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
