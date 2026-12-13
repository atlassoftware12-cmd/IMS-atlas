import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/product/model/category_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

enum BarcodeStatus { initial, loading, ready, processing, error }

class BarcodeState extends Equatable {
  const BarcodeState({
    this.status = BarcodeStatus.initial,
    this.format = BarcodeFormatType.ean13,
    this.productsWithoutBarcode = const [],
    this.productsWithBarcode = const [],
    this.categories = const [],
    this.linkedProduct,
    this.activeLabel,
    this.successMessage,
    this.errorMessage,
  });

  final BarcodeStatus status;
  final BarcodeFormatType format;
  final List<ProductModel> productsWithoutBarcode;
  final List<ProductModel> productsWithBarcode;
  final List<CategoryModel> categories;
  final ProductModel? linkedProduct;
  final BarcodeLabelData? activeLabel;
  final String? successMessage;
  final String? errorMessage;

  BarcodeState copyWith({
    BarcodeStatus? status,
    BarcodeFormatType? format,
    List<ProductModel>? productsWithoutBarcode,
    List<ProductModel>? productsWithBarcode,
    List<CategoryModel>? categories,
    ProductModel? linkedProduct,
    BarcodeLabelData? activeLabel,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return BarcodeState(
      status: status ?? this.status,
      format: format ?? this.format,
      productsWithoutBarcode:
          productsWithoutBarcode ?? this.productsWithoutBarcode,
      productsWithBarcode: productsWithBarcode ?? this.productsWithBarcode,
      categories: categories ?? this.categories,
      linkedProduct: linkedProduct ?? this.linkedProduct,
      activeLabel: activeLabel ?? this.activeLabel,
      successMessage: clearMessages ? null : successMessage,
      errorMessage: clearMessages ? null : errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        format,
        productsWithoutBarcode,
        productsWithBarcode,
        categories,
        linkedProduct,
        activeLabel,
        successMessage,
        errorMessage,
      ];
}
