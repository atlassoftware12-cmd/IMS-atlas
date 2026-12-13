import 'package:freezed_annotation/freezed_annotation.dart';

part 'product_model.freezed.dart';
part 'product_model.g.dart';

/// Core product entity backed by the SQLite `products` table.
///
/// Prices are stored as integer minor units (e.g., 10000 = Rs. 100.00) to avoid
/// floating-point rounding errors.
@freezed
abstract class ProductModel with _$ProductModel {
  const ProductModel._();

  const factory ProductModel({
    int? id,
    required String name,
    String? sku,
    String? barcode,
    String? barcodeFormat,
    int? categoryId,
    String? categoryName,
    String? brand,
    @Default(0) int purchasePriceMinor,
    @Default(0) int sellingPriceMinor,
    @Default(0) int stockQuantity,
    @Default(5) int minStockLevel,
    @Default('pcs') String unit,
    String? description,
    @Default(true) bool isActive,
    required String createdAt,
    required String updatedAt,
  }) = _ProductModel;

  factory ProductModel.fromJson(Map<String, dynamic> json) =>
      _$ProductModelFromJson(json);

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      sku: map['sku'] as String?,
      barcode: map['barcode'] as String?,
      barcodeFormat: map['barcode_format'] as String?,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String?,
      brand: map['brand'] as String?,
      purchasePriceMinor: (map['purchase_price_minor'] as num).toInt(),
      sellingPriceMinor: (map['selling_price_minor'] as num).toInt(),
      stockQuantity: (map['stock_quantity'] as num).toInt(),
      minStockLevel: (map['min_stock_level'] as num?)?.toInt() ?? 5,
      unit: (map['unit'] as String?) ?? 'pcs',
      description: map['description'] as String?,
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'sku': sku?.trim().isEmpty ?? true ? null : sku!.trim(),
      'barcode': barcode?.trim().isEmpty ?? true ? null : barcode!.trim(),
      'barcode_format': barcodeFormat,
      'category_id': categoryId,
      'brand': brand?.trim().isEmpty ?? true ? null : brand!.trim(),
      'purchase_price_minor': purchasePriceMinor,
      'selling_price_minor': sellingPriceMinor,
      'stock_quantity': stockQuantity,
      'min_stock_level': minStockLevel,
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'description':
          description?.trim().isEmpty ?? true ? null : description!.trim(),
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  bool get isOutOfStock => stockQuantity <= 0;
  bool get isLowStock => stockQuantity > 0 && stockQuantity <= minStockLevel;
  bool get hasBarcode => barcode != null && barcode!.trim().isNotEmpty;
  int get profitMarginMinor => sellingPriceMinor - purchasePriceMinor;
}
