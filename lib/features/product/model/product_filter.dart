import 'package:equatable/equatable.dart';

enum ProductStockFilter {
  all('All Stock'),
  inStock('In Stock'),
  lowStock('Low Stock'),
  outOfStock('Out of Stock');

  const ProductStockFilter(this.label);
  final String label;
}

enum ProductSortBy {
  nameAsc('Name (A-Z)'),
  nameDesc('Name (Z-A)'),
  priceAsc('Price (Low-High)'),
  priceDesc('Price (High-Low)'),
  stockAsc('Stock (Low-High)'),
  stockDesc('Stock (High-Low)'),
  newest('Newest First');

  const ProductSortBy(this.label);
  final String label;
}

/// Search, filter, and sort specification for querying products.
class ProductFilter extends Equatable {
  const ProductFilter({
    this.searchQuery = '',
    this.categoryId,
    this.stockFilter = ProductStockFilter.all,
    this.sortBy = ProductSortBy.nameAsc,
  });

  final String searchQuery;
  final int? categoryId;
  final ProductStockFilter stockFilter;
  final ProductSortBy sortBy;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      categoryId != null ||
      stockFilter != ProductStockFilter.all;

  ProductFilter copyWith({
    String? searchQuery,
    int? categoryId,
    bool clearCategory = false,
    ProductStockFilter? stockFilter,
    ProductSortBy? sortBy,
  }) {
    return ProductFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      stockFilter: stockFilter ?? this.stockFilter,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  @override
  List<Object?> get props => [searchQuery, categoryId, stockFilter, sortBy];
}
