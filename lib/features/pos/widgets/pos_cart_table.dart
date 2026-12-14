import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/single_input_dialog.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';

/// Lines of the current sale: name and unit price, a quantity stepper,
/// and the line total. Newest items stay at the bottom like a receipt.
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
      title: item.product.name,
      labelText: 'Quantity (${item.product.stockQuantity} in stock)',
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
    final palette = context.palette;

    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeSlideIn(
                scale: 0.8,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.shopping_basket_rounded,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Text('No items yet', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Scan a barcode or pick a product to start.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final showAvatar = MediaQuery.sizeOf(context).width >= 600;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      itemCount: items.length,
      separatorBuilder: (_, _) => Divider(
        indent: AppSpace.lg,
        endIndent: AppSpace.lg,
        color: palette.border,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return FadeSlideIn(
          key: ValueKey('cart-${item.productId}'),
          offset: const Offset(24, 0),
          duration: Motion.base,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.md,
              AppSpace.xs,
              AppSpace.md,
            ),
            child: Row(
              children: [
                if (showAvatar) ...[
                  InitialsAvatar(
                    label: item.product.name,
                    colorKey: item.product.categoryName,
                    size: 36,
                  ),
                  const SizedBox(width: AppSpace.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${MoneyUtils.format(item.unitPriceMinor, currencySymbol: currencySymbol)} each',
                        style: AppTypography.tabular(
                          theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                _QuantityStepper(
                  quantity: item.quantity,
                  onDecrement: () =>
                      onQuantityChanged(item.productId, item.quantity - 1),
                  onIncrement: () =>
                      onQuantityChanged(item.productId, item.quantity + 1),
                  onEdit: () => _editQuantityDialog(context, item),
                ),
                SizedBox(
                  width: 92,
                  child: AnimatedValueSwitcher(
                    valueKey: item.lineTotalMinor,
                    child: Text(
                      MoneyUtils.format(
                        item.lineTotalMinor,
                        currencySymbol: currencySymbol,
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      style: AppTypography.tabular(theme.textTheme.titleSmall),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove ${item.product.name}',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: palette.textTertiary,
                  ),
                  onPressed: () => onRemoveItem(item.productId),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    required this.onEdit,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    Widget button(IconData icon, String tip, VoidCallback onTap) => Tooltip(
      message: tip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 16, color: palette.brand),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: palette.brandSoft,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove_rounded, 'Decrease', onDecrement),
          InkWell(
            onTap: onEdit,
            child: SizedBox(
              width: 30,
              height: 30,
              child: Center(
                child: Text(
                  '$quantity',
                  style: AppTypography.tabular(theme.textTheme.labelLarge),
                ),
              ),
            ),
          ),
          button(Icons.add_rounded, 'Increase', onIncrement),
        ],
      ),
    );
  }
}
