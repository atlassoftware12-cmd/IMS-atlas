// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProductModel _$ProductModelFromJson(Map<String, dynamic> json) =>
    _ProductModel(
      id: (json['id'] as num?)?.toInt(),
      name: json['name'] as String,
      sku: json['sku'] as String?,
      barcode: json['barcode'] as String?,
      barcodeFormat: json['barcodeFormat'] as String?,
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName: json['categoryName'] as String?,
      brand: json['brand'] as String?,
      purchasePriceMinor: (json['purchasePriceMinor'] as num?)?.toInt() ?? 0,
      sellingPriceMinor: (json['sellingPriceMinor'] as num?)?.toInt() ?? 0,
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      minStockLevel: (json['minStockLevel'] as num?)?.toInt() ?? 5,
      unit: json['unit'] as String? ?? 'pcs',
      description: json['description'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );

Map<String, dynamic> _$ProductModelToJson(_ProductModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'sku': instance.sku,
      'barcode': instance.barcode,
      'barcodeFormat': instance.barcodeFormat,
      'categoryId': instance.categoryId,
      'categoryName': instance.categoryName,
      'brand': instance.brand,
      'purchasePriceMinor': instance.purchasePriceMinor,
      'sellingPriceMinor': instance.sellingPriceMinor,
      'stockQuantity': instance.stockQuantity,
      'minStockLevel': instance.minStockLevel,
      'unit': instance.unit,
      'description': instance.description,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
    };
