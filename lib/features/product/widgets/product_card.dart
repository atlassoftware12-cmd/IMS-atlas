import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:flutter/material.dart';

/// Displays a summary card for a [ProductModel] in the catalog list/grid.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.currencySymbol,
    required this.onTap,
  });

  final ProductModel product;
  final String currencySymbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stockColor = product.isOutOfStock
        ? AppColors.danger
        : product.isLowStock
            ? AppColors.warning
            : AppColors.success;

    final stockLabel = product.isOutOfStock
        ? 'Out of Stock'
        : product.isLowStock
            ? 'Low: ${product.stockQuantity} ${product.unit}'
            : '${product.stockQuantity} ${product.unit}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (product.categoryName != null)
                          Text(
                            product.categoryName!,
                            style: theme.textTheme.bodyMedium,
                          ),
                        if (product.sku != null)
                          Text(
                            'SKU: ${product.sku}',
                            style: theme.textTheme.labelSmall,
                          ),
                        if (product.hasBarcode)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.qr_code_2,
                                size: 14,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                product.barcode!,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    MoneyUtils.format(
                      product.sellingPriceMinor,
                      currencySymbol: currencySymbol,
                    ),
                    style: AppTypography.tabular(theme.textTheme.titleMedium),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: stockColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: stockColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      stockLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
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
    );
  }
}
