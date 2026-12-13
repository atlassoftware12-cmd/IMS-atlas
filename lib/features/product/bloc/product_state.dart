import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

enum ProductStatus { initial, loading, loaded, empty, submitting, error }

class ProductState extends Equatable {
  const ProductState({
    this.status = ProductStatus.initial,
    this.products = const [],
    this.categories = const [],
    this.filter = const ProductFilter(),
    this.errorMessage,
    this.actionMessage,
    this.actionError,
    this.lastSavedProduct,
    this.deletedProductId,
    this.lastCreatedCategory,
  });

  final ProductStatus status;
  final List<ProductModel> products;
  final List<CategoryModel> categories;
  final ProductFilter filter;
  final String? errorMessage;
  final String? actionMessage;
  final String? actionError;
  final ProductModel? lastSavedProduct;
  final int? deletedProductId;
  final CategoryModel? lastCreatedCategory;

  ProductState copyWith({
    ProductStatus? status,
    List<ProductModel>? products,
    List<CategoryModel>? categories,
    ProductFilter? filter,
    String? errorMessage,
    String? actionMessage,
    String? actionError,
    ProductModel? lastSavedProduct,
    int? deletedProductId,
    CategoryModel? lastCreatedCategory,
    bool clearFeedback = false,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      categories: categories ?? this.categories,
      filter: filter ?? this.filter,
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
      actionMessage: clearFeedback ? null : actionMessage,
      actionError: clearFeedback ? null : actionError,
      lastSavedProduct: clearFeedback ? null : lastSavedProduct,
      deletedProductId: clearFeedback ? null : deletedProductId,
      lastCreatedCategory: clearFeedback ? null : lastCreatedCategory,
    );
  }

  @override
  List<Object?> get props => [
        status,
        products,
        categories,
        filter,
        errorMessage,
        actionMessage,
        actionError,
        lastSavedProduct,
        deletedProductId,
        lastCreatedCategory,
      ];
}
