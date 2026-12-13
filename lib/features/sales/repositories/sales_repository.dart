import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/sales/repositories/sales_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository contract for querying completed sales and itemized invoices.
abstract interface class SalesRepository {
  ResultFuture<List<SaleModel>> getSales({
    String? searchQuery,
    PaymentMethod? paymentMethod,
  });

  ResultFuture<SaleModel> getSaleById(int saleId);
}

class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this._localDataSource);

  final SalesLocalDataSource _localDataSource;

  @override
  ResultFuture<List<SaleModel>> getSales({
    String? searchQuery,
    PaymentMethod? paymentMethod,
  }) async {
    try {
      final sales = await _localDataSource.getSales(
        searchQuery: searchQuery,
        paymentMethod: paymentMethod,
      );
      return Right(sales);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<SaleModel> getSaleById(int saleId) async {
    try {
      final sale = await _localDataSource.getSaleById(saleId);
      return Right(sale);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
