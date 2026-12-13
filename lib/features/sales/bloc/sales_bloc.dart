import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/sales/bloc/sales_event.dart';
import 'package:atlasims/features/sales/bloc/sales_state.dart';
import 'package:atlasims/features/sales/repositories/sales_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages completed invoice listing, search, and payment-method filtering.
class SalesBloc extends Bloc<SalesEvent, SalesState> {
  SalesBloc({required this._salesRepository}) : super(const SalesState()) {
    on<LoadSalesHistoryEvent>(_onLoad);
    on<SearchSalesEvent>(_onSearch);
    on<FilterSalesPaymentEvent>(_onFilterPayment);
  }

  final SalesRepository _salesRepository;

  Future<void> _onLoad(
    LoadSalesHistoryEvent event,
    Emitter<SalesState> emit,
  ) async {
    emit(state.copyWith(status: SalesStatus.loading));
    await _fetch(emit, state.searchQuery, state.paymentFilter);
  }

  Future<void> _onSearch(
    SearchSalesEvent event,
    Emitter<SalesState> emit,
  ) async {
    emit(state.copyWith(searchQuery: event.query));
    await _fetch(emit, event.query, state.paymentFilter);
  }

  Future<void> _onFilterPayment(
    FilterSalesPaymentEvent event,
    Emitter<SalesState> emit,
  ) async {
    emit(
      state.copyWith(
        paymentFilter: event.paymentMethod,
        clearPaymentFilter: event.paymentMethod == null,
      ),
    );
    await _fetch(emit, state.searchQuery, event.paymentMethod);
  }

  Future<void> _fetch(
    Emitter<SalesState> emit,
    String query,
    PaymentMethod? paymentMethod,
  ) async {
    final result = await _salesRepository.getSales(
      searchQuery: query,
      paymentMethod: paymentMethod,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: SalesStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (sales) => emit(
        state.copyWith(
          status: sales.isEmpty ? SalesStatus.empty : SalesStatus.loaded,
          sales: sales,
        ),
      ),
    );
  }
}
