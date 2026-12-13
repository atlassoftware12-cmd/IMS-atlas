import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

enum PosStatus { ready, checkingOut, checkoutSuccess, error }

class PosState extends Equatable {
  const PosState({
    this.status = PosStatus.ready,
    this.cartItems = const [],
    this.searchQuery = '',
    this.searchResults = const [],
    this.discountMinor = 0,
    this.taxRateBps = 0,
    this.completedSale,
    this.unmatchedBarcode,
    this.infoMessage,
    this.errorMessage,
  });

  final PosStatus status;
  final List<CartItemModel> cartItems;
  final String searchQuery;
  final List<ProductModel> searchResults;
  final int discountMinor;
  final int taxRateBps;
  final SaleModel? completedSale;
  final String? unmatchedBarcode;
  final String? infoMessage;
  final String? errorMessage;

  int get totalItems =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  int get subtotalMinor =>
      cartItems.fold<int>(0, (sum, item) => sum + item.lineTotalMinor);

  int get effectiveDiscountMinor =>
      discountMinor.clamp(0, subtotalMinor);

  int get taxableMinor => subtotalMinor - effectiveDiscountMinor;

  int get taxMinor => MoneyUtils.calculateTaxFromBps(taxableMinor, taxRateBps);

  int get grandTotalMinor => taxableMinor + taxMinor;

  bool get isCartEmpty => cartItems.isEmpty;

  PosState copyWith({
    PosStatus? status,
    List<CartItemModel>? cartItems,
    String? searchQuery,
    List<ProductModel>? searchResults,
    int? discountMinor,
    int? taxRateBps,
    SaleModel? completedSale,
    bool clearCompletedSale = false,
    String? unmatchedBarcode,
    String? infoMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return PosState(
      status: status ?? this.status,
      cartItems: cartItems ?? this.cartItems,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: searchResults ?? this.searchResults,
      discountMinor: discountMinor ?? this.discountMinor,
      taxRateBps: taxRateBps ?? this.taxRateBps,
      completedSale:
          clearCompletedSale ? null : (completedSale ?? this.completedSale),
      unmatchedBarcode: clearFeedback ? null : unmatchedBarcode,
      infoMessage: clearFeedback ? null : infoMessage,
      errorMessage: clearFeedback ? null : errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        cartItems,
        searchQuery,
        searchResults,
        discountMinor,
        taxRateBps,
        completedSale,
        unmatchedBarcode,
        infoMessage,
        errorMessage,
      ];
}
