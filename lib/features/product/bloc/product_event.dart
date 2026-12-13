import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

sealed class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

final class LoadProductsEvent extends ProductEvent {
  const LoadProductsEvent({this.filter});

  final ProductFilter? filter;

  @override
  List<Object?> get props => [filter];
}

final class SearchProductsEvent extends ProductEvent {
  const SearchProductsEvent(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class FilterProductsEvent extends ProductEvent {
  const FilterProductsEvent({
    this.categoryId,
    this.clearCategory = false,
    this.stockFilter,
    this.sortBy,
  });

  final int? categoryId;
  final bool clearCategory;
  final ProductStockFilter? stockFilter;
  final ProductSortBy? sortBy;

  @override
  List<Object?> get props => [categoryId, clearCategory, stockFilter, sortBy];
}

final class ResetProductFiltersEvent extends ProductEvent {
  const ResetProductFiltersEvent();
}

final class AddProductEvent extends ProductEvent {
  const AddProductEvent(this.product);

  final ProductModel product;

  @override
  List<Object?> get props => [product];
}

final class UpdateProductEvent extends ProductEvent {
  const UpdateProductEvent(this.product);

  final ProductModel product;

  @override
  List<Object?> get props => [product];
}

final class DeleteProductEvent extends ProductEvent {
  const DeleteProductEvent(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

final class AddCategoryEvent extends ProductEvent {
  const AddCategoryEvent({required this.name, this.description});

  final String name;
  final String? description;

  @override
  List<Object?> get props => [name, description];
}

final class ClearProductFeedbackEvent extends ProductEvent {
  const ClearProductFeedbackEvent();
}
