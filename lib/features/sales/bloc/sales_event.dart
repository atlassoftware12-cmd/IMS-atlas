import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:equatable/equatable.dart';

sealed class SalesEvent extends Equatable {
  const SalesEvent();

  @override
  List<Object?> get props => [];
}

final class LoadSalesHistoryEvent extends SalesEvent {
  const LoadSalesHistoryEvent();
}

final class SearchSalesEvent extends SalesEvent {
  const SearchSalesEvent(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class FilterSalesPaymentEvent extends SalesEvent {
  const FilterSalesPaymentEvent(this.paymentMethod);

  final PaymentMethod? paymentMethod;

  @override
  List<Object?> get props => [paymentMethod];
}
