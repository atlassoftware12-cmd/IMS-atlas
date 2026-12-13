import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:equatable/equatable.dart';

enum SalesStatus { initial, loading, loaded, empty, error }

class SalesState extends Equatable {
  const SalesState({
    this.status = SalesStatus.initial,
    this.sales = const [],
    this.searchQuery = '',
    this.paymentFilter,
    this.errorMessage,
  });

  final SalesStatus status;
  final List<SaleModel> sales;
  final String searchQuery;
  final PaymentMethod? paymentFilter;
  final String? errorMessage;

  int get totalRevenueMinor =>
      sales.fold<int>(0, (sum, s) => sum + s.grandTotalMinor);

  SalesState copyWith({
    SalesStatus? status,
    List<SaleModel>? sales,
    String? searchQuery,
    PaymentMethod? paymentFilter,
    bool clearPaymentFilter = false,
    String? errorMessage,
  }) {
    return SalesState(
      status: status ?? this.status,
      sales: sales ?? this.sales,
      searchQuery: searchQuery ?? this.searchQuery,
      paymentFilter:
          clearPaymentFilter ? null : (paymentFilter ?? this.paymentFilter),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        sales,
        searchQuery,
        paymentFilter,
        errorMessage,
      ];
}
