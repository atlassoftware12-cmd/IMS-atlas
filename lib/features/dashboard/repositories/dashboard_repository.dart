import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:atlasims/features/dashboard/model/dashboard_stats_model.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_local_data_source.dart';
import 'package:dartz/dartz.dart';

/// Repository contract for loading dashboard analytics.
abstract interface class DashboardRepository {
  ResultFuture<DashboardStatsModel> getDashboardStats();
}

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._localDataSource);

  final DashboardLocalDataSource _localDataSource;

  @override
  ResultFuture<DashboardStatsModel> getDashboardStats() async {
    try {
      final stats = await _localDataSource.loadDashboardStats();
      return Right(stats);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
