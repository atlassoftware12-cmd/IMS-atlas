import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages product catalog loading, search/filter/sort, CRUD, and categories.
class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc({required this._productRepository})
      : super(const ProductState()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<SearchProductsEvent>(_onSearchProducts);
    on<FilterProductsEvent>(_onFilterProducts);
    on<ResetProductFiltersEvent>(_onResetFilters);
    on<AddProductEvent>(_onAddProduct);
    on<UpdateProductEvent>(_onUpdateProduct);
    on<DeleteProductEvent>(_onDeleteProduct);
    on<AddCategoryEvent>(_onAddCategory);
    on<ClearProductFeedbackEvent>(_onClearFeedback);
  }

  final ProductRepository _productRepository;

  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final activeFilter = event.filter ?? state.filter;
    emit(
      state.copyWith(
        status: ProductStatus.loading,
        filter: activeFilter,
        clearFeedback: true,
      ),
    );
    await _fetchAndEmit(emit, activeFilter);
  }

  Future<void> _onSearchProducts(
    SearchProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final nextFilter = state.filter.copyWith(searchQuery: event.query);
    emit(state.copyWith(filter: nextFilter, clearFeedback: true));
    await _fetchAndEmit(emit, nextFilter);
  }

  Future<void> _onFilterProducts(
    FilterProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final nextFilter = state.filter.copyWith(
      categoryId: event.categoryId,
      clearCategory: event.clearCategory,
      stockFilter: event.stockFilter,
      sortBy: event.sortBy,
    );
    emit(state.copyWith(filter: nextFilter, clearFeedback: true));
    await _fetchAndEmit(emit, nextFilter);
  }

  Future<void> _onResetFilters(
    ResetProductFiltersEvent event,
    Emitter<ProductState> emit,
  ) async {
    const defaultFilter = ProductFilter();
    emit(
      state.copyWith(
        status: ProductStatus.loading,
        filter: defaultFilter,
        clearFeedback: true,
      ),
    );
    await _fetchAndEmit(emit, defaultFilter);
  }

  Future<void> _onAddProduct(
    AddProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting, clearFeedback: true));
    final result = await _productRepository.createProduct(event.product);
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: state.products.isEmpty
                ? ProductStatus.empty
                : ProductStatus.loaded,
            actionError: failure.message,
          ),
        );
      },
      (created) async {
        await _fetchAndEmit(
          emit,
          state.filter,
          actionMessage: 'Product "${created.name}" added.',
          lastSavedProduct: created,
        );
      },
    );
  }

  Future<void> _onUpdateProduct(
    UpdateProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting, clearFeedback: true));
    final result = await _productRepository.updateProduct(event.product);
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: state.products.isEmpty
                ? ProductStatus.empty
                : ProductStatus.loaded,
            actionError: failure.message,
          ),
        );
      },
      (updated) async {
        await _fetchAndEmit(
          emit,
          state.filter,
          actionMessage: 'Product "${updated.name}" updated.',
          lastSavedProduct: updated,
        );
      },
    );
  }

  Future<void> _onDeleteProduct(
    DeleteProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting, clearFeedback: true));
    final result = await _productRepository.deleteProduct(event.productId);
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: state.products.isEmpty
                ? ProductStatus.empty
                : ProductStatus.loaded,
            actionError: failure.message,
          ),
        );
      },
      (_) async {
        await _fetchAndEmit(
          emit,
          state.filter,
          actionMessage: 'Product deleted.',
          deletedProductId: event.productId,
        );
      },
    );
  }

  Future<void> _onAddCategory(
    AddCategoryEvent event,
    Emitter<ProductState> emit,
  ) async {
    final result = await _productRepository.createCategory(
      event.name,
      description: event.description,
    );
    await result.fold(
      (failure) async {
        emit(state.copyWith(actionError: failure.message));
      },
      (created) async {
        final categoriesResult = await _productRepository.getCategories();
        categoriesResult.fold(
          (failure) => emit(state.copyWith(actionError: failure.message)),
          (categories) => emit(
            state.copyWith(
              categories: categories,
              actionMessage: 'Category "${created.name}" created.',
              lastCreatedCategory: created,
            ),
          ),
        );
      },
    );
  }

  void _onClearFeedback(
    ClearProductFeedbackEvent event,
    Emitter<ProductState> emit,
  ) {
    emit(state.copyWith(clearFeedback: true));
  }

  Future<void> _fetchAndEmit(
    Emitter<ProductState> emit,
    ProductFilter filter, {
    String? actionMessage,
    ProductModel? lastSavedProduct,
    int? deletedProductId,
  }) async {
    final productsResult = await _productRepository.getProducts(filter);
    final categoriesResult = await _productRepository.getCategories();

    final categories = categoriesResult.getOrElse(() => state.categories);

    productsResult.fold(
      (failure) => emit(
        state.copyWith(
          status: ProductStatus.error,
          categories: categories,
          errorMessage: failure.message,
        ),
      ),
      (products) => emit(
        state.copyWith(
          status:
              products.isEmpty ? ProductStatus.empty : ProductStatus.loaded,
          products: products,
          categories: categories,
          filter: filter,
          actionMessage: actionMessage,
          lastSavedProduct: lastSavedProduct,
          deletedProductId: deletedProductId,
        ),
      ),
    );
  }
}
