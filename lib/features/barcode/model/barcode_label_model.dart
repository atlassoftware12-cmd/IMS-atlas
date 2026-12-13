import 'package:equatable/equatable.dart';

enum BarcodeFormatType {
  ean13('EAN-13'),
  code128('CODE-128');

  const BarcodeFormatType(this.label);
  final String label;

  static BarcodeFormatType fromStorage(String? value) {
    if (value != null && value.toUpperCase().contains('EAN')) {
      return BarcodeFormatType.ean13;
    }
    return BarcodeFormatType.code128;
  }
}

/// Immutable payload describing a printable / downloadable product barcode label.
class BarcodeLabelData extends Equatable {
  const BarcodeLabelData({
    required this.storeName,
    required this.productName,
    required this.priceText,
    required this.barcodeValue,
    required this.format,
    this.quantity = 1,
    this.sku,
  });

  final String storeName;
  final String productName;
  final String priceText;
  final String barcodeValue;
  final BarcodeFormatType format;
  final int quantity;
  final String? sku;

  BarcodeLabelData copyWith({
    String? storeName,
    String? productName,
    String? priceText,
    String? barcodeValue,
    BarcodeFormatType? format,
    int? quantity,
    String? sku,
  }) {
    return BarcodeLabelData(
      storeName: storeName ?? this.storeName,
      productName: productName ?? this.productName,
      priceText: priceText ?? this.priceText,
      barcodeValue: barcodeValue ?? this.barcodeValue,
      format: format ?? this.format,
      quantity: quantity ?? this.quantity,
      sku: sku ?? this.sku,
    );
  }

  @override
  List<Object?> get props => [
        storeName,
        productName,
        priceText,
        barcodeValue,
        format,
        quantity,
        sku,
      ];
}
