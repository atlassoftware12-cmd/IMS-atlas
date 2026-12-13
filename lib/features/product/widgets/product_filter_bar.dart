import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:flutter/material.dart';

/// Category chips plus compact stock and sort menus.
class ProductFilterBar extends StatelessWidget {
  const ProductFilterBar({
    super.key,
    required this.categories,
    required this.filter,
    required this.onCategoryChanged,
    required this.onStockFilterChanged,
    required this.onSortChanged,
    required this.onReset,
  });

  final List<CategoryModel> categories;
  final ProductFilter filter;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<ProductStockFilter> onStockFilterChanged;
  final ValueChanged<ProductSortBy> onSortChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final menus = [
      MenuSelect<ProductStockFilter>(
        label: 'Stock',
        value: filter.stockFilter,
        options: ProductStockFilter.values,
        optionLabel: (v) => v.label,
        onSelected: onStockFilterChanged,
      ),
      MenuSelect<ProductSortBy>(
        label: 'Sort',
        value: filter.sortBy,
        options: ProductSortBy.values,
        optionLabel: (v) => v.label,
        onSelected: onSortChanged,
      ),
      if (filter.hasActiveFilters)
        TextButton(onPressed: onReset, child: const Text('Reset')),
    ];

    final chips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: filter.categoryId == null,
            onSelected: (_) => onCategoryChanged(null),
          ),
          for (final category in categories) ...[
            const SizedBox(width: AppSpace.sm),
            ChoiceChip(
              label: Text(category.name),
              selected: filter.categoryId == category.id,
              onSelected: (_) => onCategoryChanged(
                filter.categoryId == category.id ? null : category.id,
              ),
            ),
          ],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 900) {
          return Row(
            children: [
              Expanded(child: chips),
              const SizedBox(width: AppSpace.lg),
              for (final m in menus) ...[m, const SizedBox(width: AppSpace.sm)],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            chips,
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: menus,
            ),
          ],
        );
      },
    );
  }
}
