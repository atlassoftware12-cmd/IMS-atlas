import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

sealed class BarcodeEvent extends Equatable {
  const BarcodeEvent();

  @override
  List<Object?> get props => [];
}

final class LoadBarcodeWorkspaceEvent extends BarcodeEvent {
  const LoadBarcodeWorkspaceEvent();
}

final class ChangeBarcodeFormatEvent extends BarcodeEvent {
  const ChangeBarcodeFormatEvent(this.format);

  final BarcodeFormatType format;

  @override
  List<Object?> get props => [format];
}

final class GenerateForExistingProductEvent extends BarcodeEvent {
  const GenerateForExistingProductEvent({
    required this.productId,
    required this.labelQuantity,
    required this.storeName,
    required this.currencySymbol,
    required this.ean13Prefix,
  });

  final int productId;
  final int labelQuantity;
  final String storeName;
  final String currencySymbol;
  final String ean13Prefix;

  @override
  List<Object?> get props => [
        productId,
        labelQuantity,
        storeName,
        currencySymbol,
        ean13Prefix,
      ];
}

final class CreateProductAndGenerateBarcodeEvent extends BarcodeEvent {
  const CreateProductAndGenerateBarcodeEvent({
    required this.name,
    required this.sellingPriceMinor,
    required this.stockQuantity,
    required this.labelQuantity,
    this.categoryId,
    this.sku,
    required this.storeName,
    required this.currencySymbol,
    required this.ean13Prefix,
  });

  final String name;
  final int sellingPriceMinor;
  final int stockQuantity;
  final int labelQuantity;
  final int? categoryId;
  final String? sku;
  final String storeName;
  final String currencySymbol;
  final String ean13Prefix;

  @override
  List<Object?> get props => [
        name,
        sellingPriceMinor,
        stockQuantity,
        labelQuantity,
        categoryId,
        sku,
        storeName,
        currencySymbol,
        ean13Prefix,
      ];
}

final class PreviewExistingBarcodeEvent extends BarcodeEvent {
  const PreviewExistingBarcodeEvent({
    required this.product,
    required this.labelQuantity,
    required this.storeName,
    required this.currencySymbol,
  });

  final ProductModel product;
  final int labelQuantity;
  final String storeName;
  final String currencySymbol;

  @override
  List<Object?> get props => [product, labelQuantity, storeName, currencySymbol];
}

final class UpdateLabelQuantityEvent extends BarcodeEvent {
  const UpdateLabelQuantityEvent(this.quantity);

  final int quantity;

  @override
  List<Object?> get props => [quantity];
}

final class PrintBarcodeLabelsEvent extends BarcodeEvent {
  const PrintBarcodeLabelsEvent();
}

final class SaveBarcodePdfEvent extends BarcodeEvent {
  const SaveBarcodePdfEvent();
}

final class SaveBarcodeImageEvent extends BarcodeEvent {
  const SaveBarcodeImageEvent();
}

final class ClearBarcodeFeedbackEvent extends BarcodeEvent {
  const ClearBarcodeFeedbackEvent();
}
