import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository repository;
  late ProductModel sampleProduct;
  late CategoryModel sampleCategory;

  setUpAll(() {
    registerFallbackValue(const ProductFilter());
    registerFallbackValue(
      ProductModel(
        name: 'Fallback',
        createdAt: '2026-01-01T00:00:00Z',
        updatedAt: '2026-01-01T00:00:00Z',
      ),
    );
  });

  setUp(() {
    repository = MockProductRepository();
    const now = '2026-01-01T00:00:00Z';
    sampleCategory = const CategoryModel(
      id: 1,
      name: 'Beverages',
      createdAt: now,
      updatedAt: now,
    );
    sampleProduct = const ProductModel(
      id: 1,
      name: 'Coke 500ml',
      barcode: '8901234567890',
      categoryId: 1,
      categoryName: 'Beverages',
      purchasePriceMinor: 8000,
      sellingPriceMinor: 10000,
      stockQuantity: 25,
      createdAt: now,
      updatedAt: now,
    );

    when(() => repository.getCategories())
        .thenAnswer((_) async => Right([sampleCategory]));
  });

  blocTest<ProductBloc, ProductState>(
    'emits loading then loaded when LoadProductsEvent succeeds',
    build: () {
      when(() => repository.getProducts(any()))
          .thenAnswer((_) async => Right([sampleProduct]));
      return ProductBloc(productRepository: repository);
    },
    act: (bloc) => bloc.add(const LoadProductsEvent()),
    expect: () => [
      const ProductState(status: ProductStatus.loading),
      ProductState(
        status: ProductStatus.loaded,
        products: [sampleProduct],
        categories: [sampleCategory],
      ),
    ],
  );

  blocTest<ProductBloc, ProductState>(
    'emits actionError when AddProductEvent hits duplicate barcode',
    build: () {
      when(() => repository.createProduct(any())).thenAnswer(
        (_) async => const Left(
          DuplicateEntryFailure('Barcode is already assigned.'),
        ),
      );
      return ProductBloc(productRepository: repository);
    },
    act: (bloc) => bloc.add(AddProductEvent(sampleProduct)),
    expect: () => [
      const ProductState(status: ProductStatus.submitting),
      const ProductState(
        status: ProductStatus.empty,
        actionError: 'Barcode is already assigned.',
      ),
    ],
  );

  blocTest<ProductBloc, ProductState>(
    'emits updated products and actionMessage when AddProductEvent succeeds',
    build: () {
      when(() => repository.createProduct(any()))
          .thenAnswer((_) async => Right(sampleProduct));
      when(() => repository.getProducts(any()))
          .thenAnswer((_) async => Right([sampleProduct]));
      return ProductBloc(productRepository: repository);
    },
    act: (bloc) => bloc.add(AddProductEvent(sampleProduct)),
    expect: () => [
      const ProductState(status: ProductStatus.submitting),
      ProductState(
        status: ProductStatus.loaded,
        products: [sampleProduct],
        categories: [sampleCategory],
        actionMessage: 'Product "Coke 500ml" added.',
        lastSavedProduct: sampleProduct,
      ),
    ],
  );
}
