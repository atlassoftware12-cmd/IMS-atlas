import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository contract for managing products and categories.
abstract interface class ProductRepository {
  ResultFuture<List<ProductModel>> getProducts(ProductFilter filter);
  ResultFuture<ProductModel> getProductById(int id);
  ResultFuture<ProductModel> getProductByBarcode(String barcode);
  ResultFuture<ProductModel> createProduct(ProductModel product);
  ResultFuture<ProductModel> updateProduct(ProductModel product);
  ResultVoid deleteProduct(int id);
  ResultFuture<List<CategoryModel>> getCategories();
  ResultFuture<CategoryModel> createCategory(String name, {String? description});
}

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._localDataSource);

  final ProductLocalDataSource _localDataSource;

  @override
  ResultFuture<List<ProductModel>> getProducts(ProductFilter filter) async {
    try {
      final products = await _localDataSource.getProducts(filter);
      return Right(products);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> getProductById(int id) async {
    try {
      final product = await _localDataSource.getProductById(id);
      return Right(product);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> getProductByBarcode(String barcode) async {
    try {
      final product = await _localDataSource.getProductByBarcode(barcode);
      return Right(product);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> createProduct(ProductModel product) async {
    try {
      final created = await _localDataSource.createProduct(product);
      return Right(created);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ProductModel> updateProduct(ProductModel product) async {
    try {
      final updated = await _localDataSource.updateProduct(product);
      return Right(updated);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultVoid deleteProduct(int id) async {
    try {
      await _localDataSource.deleteProduct(id);
      return const Right(unit);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<List<CategoryModel>> getCategories() async {
    try {
      final categories = await _localDataSource.getCategories();
      return Right(categories);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<CategoryModel> createCategory(
    String name, {
    String? description,
  }) async {
    try {
      final created = await _localDataSource.createCategory(
        name,
        description: description,
      );
      return Right(created);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
