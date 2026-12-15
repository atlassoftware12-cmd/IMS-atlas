import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

sealed class PosEvent extends Equatable {
  const PosEvent();

  @override
  List<Object?> get props => [];
}

final class PosInitEvent extends PosEvent {
  const PosInitEvent({this.defaultTaxRateBps = 0});

  final int defaultTaxRateBps;

  @override
  List<Object?> get props => [defaultTaxRateBps];
}

final class PosSearchProductsEvent extends PosEvent {
  const PosSearchProductsEvent(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class PosBarcodeScannedEvent extends PosEvent {
  const PosBarcodeScannedEvent(
    this.rawBarcode, {
    required this.allowNegativeStock,
    this.fromCamera = true,
  });

  final String rawBarcode;
  final bool allowNegativeStock;
  final bool fromCamera;

  @override
  List<Object?> get props => [rawBarcode, allowNegativeStock, fromCamera];
}

final class PosAddProductEvent extends PosEvent {
  const PosAddProductEvent(
    this.product, {
    required this.allowNegativeStock,
  });

  final ProductModel product;
  final bool allowNegativeStock;

  @override
  List<Object?> get props => [product, allowNegativeStock];
}

final class PosUpdateQuantityEvent extends PosEvent {
  const PosUpdateQuantityEvent({
    required this.productId,
    required this.quantity,
    required this.allowNegativeStock,
  });

  final int productId;
  final int quantity;
  final bool allowNegativeStock;

  @override
  List<Object?> get props => [productId, quantity, allowNegativeStock];
}

final class PosRemoveCartItemEvent extends PosEvent {
  const PosRemoveCartItemEvent(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

final class PosUpdateDiscountEvent extends PosEvent {
  const PosUpdateDiscountEvent(this.discountMinor);

  final int discountMinor;

  @override
  List<Object?> get props => [discountMinor];
}

final class PosUpdateTaxRateEvent extends PosEvent {
  const PosUpdateTaxRateEvent(this.taxRateBps);

  final int taxRateBps;

  @override
  List<Object?> get props => [taxRateBps];
}

final class PosClearCartEvent extends PosEvent {
  const PosClearCartEvent();
}

final class PosCheckoutEvent extends PosEvent {
  const PosCheckoutEvent({
    required this.paidMinor,
    required this.paymentMethod,
    required this.allowNegativeStock,
    this.customerName,
    this.customerId,
    this.notes,
  });

  final int paidMinor;
  final PaymentMethod paymentMethod;
  final bool allowNegativeStock;
  final String? customerName;
  final int? customerId;
  final String? notes;

  @override
  List<Object?> get props => [
        customerId,
        paidMinor,
        paymentMethod,
        allowNegativeStock,
        customerName,
        notes,
      ];
}

final class PosStartNewBillEvent extends PosEvent {
  const PosStartNewBillEvent();
}

final class PosClearFeedbackEvent extends PosEvent {
  const PosClearFeedbackEvent();
}
