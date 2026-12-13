import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/confirm_dialog.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Displays complete details for a single product with Edit and Delete actions.
class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({super.key, required this.productId});

  final int productId;

  Future<void> _confirmDelete(BuildContext context, String productName) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Product',
      message:
          'Delete "$productName"? Historical sales records will remain intact, '
          'but this product will no longer appear in active catalog or POS search.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<ProductBloc>().add(DeleteProductEvent(productId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.select<SettingsBloc, String>(
      (bloc) => bloc.state.settings?.currencySymbol ?? 'Rs.',
    );

    return BlocConsumer<ProductBloc, ProductState>(
      listener: (context, state) {
        if (state.deletedProductId == productId) {
          context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
          if (context.mounted) {
            context.pop();
          }
        } else if (state.actionError != null) {
          context.showErrorSnackBar(state.actionError!);
          context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
        }
      },
      builder: (context, state) {
        final product =
            state.products.where((p) => p.id == productId).firstOrNull;

        if (product == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Product Details')),
            body: ErrorStateWidget(
              message: 'Product #$productId was not found.',
              onRetry: () =>
                  context.read<ProductBloc>().add(const LoadProductsEvent()),
            ),
          );
        }

        final createdDate =
            DateTime.tryParse(product.createdAt)?.formattedDateTime ??
                product.createdAt;
        final updatedDate =
            DateTime.tryParse(product.updatedAt)?.formattedDateTime ??
                product.updatedAt;

        final stockColor = product.isOutOfStock
            ? AppColors.danger
            : product.isLowStock
                ? AppColors.warning
                : AppColors.success;

        return Scaffold(
          appBar: AppBar(
            title: Text(product.name),
            actions: [
              IconButton(
                tooltip: 'Edit product',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    context.push(AppRoutes.productEdit(productId)),
              ),
              IconButton(
                tooltip: 'Delete product',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, product.name),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: context.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            label: Text(
                              product.categoryName ?? 'Uncategorized',
                            ),
                          ),
                          Chip(
                            backgroundColor:
                                stockColor.withValues(alpha: 0.12),
                            label: Text(
                              'Stock: ${product.stockQuantity} ${product.unit}',
                              style: TextStyle(
                                color: stockColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    _DetailTile(
                      label: 'Product ID',
                      value: '#${product.id}',
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'SKU',
                      value: product.sku ?? 'Not assigned',
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Barcode',
                      value: product.barcode ?? 'No barcode assigned',
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Brand',
                      value: product.brand ?? '—',
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Purchase Price',
                      value: MoneyUtils.format(
                        product.purchasePriceMinor,
                        currencySymbol: currencySymbol,
                      ),
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Selling Price',
                      value: MoneyUtils.format(
                        product.sellingPriceMinor,
                        currencySymbol: currencySymbol,
                      ),
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Unit Margin',
                      value: MoneyUtils.format(
                        product.profitMarginMinor,
                        currencySymbol: currencySymbol,
                      ),
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Minimum Stock Level',
                      value: '${product.minStockLevel} ${product.unit}',
                    ),
                    const Divider(height: 1),
                    _DetailTile(
                      label: 'Description',
                      value: product.description ?? '—',
                    ),
                    const Divider(height: 1),
                    _DetailTile(label: 'Created Date', value: createdDate),
                    const Divider(height: 1),
                    _DetailTile(label: 'Updated Date', value: updatedDate),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    );
  }
}
