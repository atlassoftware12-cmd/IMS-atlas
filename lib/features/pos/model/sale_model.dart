import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:equatable/equatable.dart';

enum PaymentMethod {
  cash('Cash'),
  card('Card'),
  qr('QR / Digital'),
  credit('Credit');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromStorage(String raw) {
    return PaymentMethod.values.firstWhere(
      (e) => e.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => PaymentMethod.cash,
    );
  }
}

/// Immutable persisted invoice line item preserving historical product name & price.
class SaleItemModel extends Equatable {
  const SaleItemModel({
    this.id,
    this.saleId,
    this.productId,
    required this.productName,
    this.sku,
    this.barcode,
    required this.unitPriceMinor,
    required this.quantity,
    required this.lineTotalMinor,
  });

  final int? id;
  final int? saleId;
  final int? productId;
  final String productName;
  final String? sku;
  final String? barcode;
  final int unitPriceMinor;
  final int quantity;
  final int lineTotalMinor;

  factory SaleItemModel.fromMap(Map<String, dynamic> map) {
    return SaleItemModel(
      id: map['id'] as int?,
      saleId: map['sale_id'] as int?,
      productId: map['product_id'] as int?,
      productName: map['product_name'] as String,
      sku: map['sku'] as String?,
      barcode: map['barcode'] as String?,
      unitPriceMinor: (map['unit_price_minor'] as num).toInt(),
      quantity: (map['quantity'] as num).toInt(),
      lineTotalMinor: (map['line_total_minor'] as num).toInt(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        saleId,
        productId,
        productName,
        sku,
        barcode,
        unitPriceMinor,
        quantity,
        lineTotalMinor,
      ];
}

/// Immutable persisted invoice header with its line items.
class SaleModel extends Equatable {
  const SaleModel({
    this.id,
    required this.invoiceNumber,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.taxRateBps,
    required this.taxMinor,
    required this.grandTotalMinor,
    required this.paidMinor,
    required this.changeMinor,
    required this.paymentMethod,
    required this.totalItems,
    this.customerName,
    this.customerId,
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  final int? id;
  final String invoiceNumber;
  final int subtotalMinor;
  final int discountMinor;
  final int taxRateBps;
  final int taxMinor;
  final int grandTotalMinor;
  final int paidMinor;
  final int changeMinor;
  final PaymentMethod paymentMethod;
  final int totalItems;
  final String? customerName;
  final int? customerId;
  final String? notes;
  final String createdAt;
  final List<SaleItemModel> items;

  factory SaleModel.fromMap(
    Map<String, dynamic> map, {
    List<SaleItemModel> items = const [],
  }) {
    return SaleModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String,
      subtotalMinor: (map['subtotal_minor'] as num).toInt(),
      discountMinor: (map['discount_minor'] as num).toInt(),
      taxRateBps: (map['tax_rate_bps'] as num).toInt(),
      taxMinor: (map['tax_minor'] as num).toInt(),
      grandTotalMinor: (map['grand_total_minor'] as num).toInt(),
      paidMinor: (map['paid_minor'] as num).toInt(),
      changeMinor: (map['change_minor'] as num).toInt(),
      paymentMethod: PaymentMethod.fromStorage(map['payment_method'] as String),
      totalItems: (map['total_items'] as num).toInt(),
      customerName: map['customer_name'] as String?,
      customerId: map['customer_id'] as int?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
      items: items,
    );
  }

  @override
  List<Object?> get props => [
        id,
        invoiceNumber,
        subtotalMinor,
        discountMinor,
        taxRateBps,
        taxMinor,
        grandTotalMinor,
        paidMinor,
        changeMinor,
        paymentMethod,
        totalItems,
        customerName,
        customerId,
        notes,
        createdAt,
        items,
      ];
}

/// Checkout payload submitted from POS to persist a sale atomically.
class CheckoutRequest extends Equatable {
  const CheckoutRequest({
    required this.items,
    required this.discountMinor,
    required this.taxRateBps,
    required this.paidMinor,
    required this.paymentMethod,
    required this.allowNegativeStock,
    this.customerName,
    this.customerId,
    this.notes,
  });

  final List<CartItemModel> items;
  final int discountMinor;
  final int taxRateBps;
  final int paidMinor;
  final PaymentMethod paymentMethod;
  final bool allowNegativeStock;
  final String? customerName;
  final int? customerId;
  final String? notes;

  @override
  List<Object?> get props => [
        customerId,
        items,
        discountMinor,
        taxRateBps,
        paidMinor,
        paymentMethod,
        allowNegativeStock,
        customerName,
        notes,
      ];
}
