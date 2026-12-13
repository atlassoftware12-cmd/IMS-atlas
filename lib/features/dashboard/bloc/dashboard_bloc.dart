import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_state.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Loads real-time KPIs, charts, stock alerts, and recent sales for Dashboard.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({required this._dashboardRepository})
      : super(const DashboardState()) {
    on<LoadDashboardEvent>(_onLoad);
  }

  final DashboardRepository _dashboardRepository;

  Future<void> _onLoad(
    LoadDashboardEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(status: DashboardStatus.loading));
    final result = await _dashboardRepository.getDashboardStats();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: DashboardStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (stats) => emit(
        state.copyWith(
          status: DashboardStatus.loaded,
          stats: stats,
        ),
      ),
    );
  }
}
