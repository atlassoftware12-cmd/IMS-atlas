import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/single_input_dialog.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:flutter/material.dart';

/// Supermarket-style billing table for active POS cart items.
class PosCartTable extends StatelessWidget {
  const PosCartTable({
    super.key,
    required this.items,
    required this.currencySymbol,
    required this.onQuantityChanged,
    required this.onRemoveItem,
  });

  final List<CartItemModel> items;
  final String currencySymbol;
  final void Function(int productId, int newQuantity) onQuantityChanged;
  final void Function(int productId) onRemoveItem;

  Future<void> _editQuantityDialog(
    BuildContext context,
    CartItemModel item,
  ) async {
    final raw = await showSingleInputDialog(
      context,
      title: 'Quantity: ${item.product.name}',
      labelText: 'Quantity (Available: ${item.product.stockQuantity})',
      initialValue: '${item.quantity}',
      keyboardType: TextInputType.number,
    );
    if (raw != null) {
      final parsed = int.tryParse(raw.trim());
      if (parsed != null) {
        onQuantityChanged(item.productId, parsed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 44,
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
              Text('Cart is empty', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Scan a barcode or tap a product to start billing.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text('Product', style: theme.textTheme.labelLarge),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Price',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 108,
                child: Text(
                  'Qty',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Total',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              const SizedBox(width: 36),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Stock: ${item.product.stockQuantity} ${item.product.unit}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        MoneyUtils.format(
                          item.unitPriceMinor,
                          currencySymbol: currencySymbol,
                        ),
                        textAlign: TextAlign.right,
                        style: AppTypography.tabular(theme.textTheme.bodyMedium),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 108,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 30,
                            ),
                            icon: const Icon(Icons.remove_circle_outline, size: 20),
                            onPressed: () => onQuantityChanged(
                              item.productId,
                              item.quantity - 1,
                            ),
                          ),
                          InkWell(
                            onTap: () => _editQuantityDialog(context, item),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Text(
                                '${item.quantity}',
                                style: AppTypography.tabular(
                                  theme.textTheme.titleMedium,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 30,
                            ),
                            icon: const Icon(Icons.add_circle_outline, size: 20),
                            onPressed: () => onQuantityChanged(
                              item.productId,
                              item.quantity + 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        MoneyUtils.format(
                          item.lineTotalMinor,
                          currencySymbol: currencySymbol,
                        ),
                        textAlign: TextAlign.right,
                        style: AppTypography.tabular(theme.textTheme.labelLarge),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Remove item',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: theme.colorScheme.error,
                        ),
                        onPressed: () => onRemoveItem(item.productId),
                      ),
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
