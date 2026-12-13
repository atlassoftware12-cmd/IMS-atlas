import 'package:atlasims/features/dashboard/model/dashboard_stats_model.dart';
import 'package:equatable/equatable.dart';

enum DashboardStatus { initial, loading, loaded, error }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.stats,
    this.errorMessage,
  });

  final DashboardStatus status;
  final DashboardStatsModel? stats;
  final String? errorMessage;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardStatsModel? stats,
    String? errorMessage,
  }) {
    return DashboardState(
      status: status ?? this.status,
      stats: stats ?? this.stats,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, stats, errorMessage];
}
