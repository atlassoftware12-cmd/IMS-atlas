import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:flutter/material.dart';

/// Filter and sort controls for the product catalog.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('All Categories'),
                selected: filter.categoryId == null,
                onSelected: (_) => onCategoryChanged(null),
              ),
              const SizedBox(width: 8),
              for (final category in categories) ...[
                FilterChip(
                  label: Text(category.name),
                  selected: filter.categoryId == category.id,
                  onSelected: (_) => onCategoryChanged(
                    filter.categoryId == category.id ? null : category.id,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<ProductStockFilter>(
                initialValue: filter.stockFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Stock Status',
                  isDense: true,
                ),
                items: [
                  for (final sf in ProductStockFilter.values)
                    DropdownMenuItem(value: sf, child: Text(sf.label)),
                ],
                onChanged: (value) {
                  if (value != null) onStockFilterChanged(value);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<ProductSortBy>(
                initialValue: filter.sortBy,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Sort By',
                  isDense: true,
                ),
                items: [
                  for (final sort in ProductSortBy.values)
                    DropdownMenuItem(value: sort, child: Text(sort.label)),
                ],
                onChanged: (value) {
                  if (value != null) onSortChanged(value);
                },
              ),
            ),
            if (filter.hasActiveFilters) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Reset filters',
                icon: const Icon(Icons.filter_alt_off_outlined),
                onPressed: onReset,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
