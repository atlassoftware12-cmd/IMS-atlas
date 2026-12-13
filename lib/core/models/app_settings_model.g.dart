// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppSettingsModel _$AppSettingsModelFromJson(Map<String, dynamic> json) =>
    _AppSettingsModel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      storeName: json['storeName'] as String? ?? 'ATLAS STORE',
      storeAddress: json['storeAddress'] as String?,
      storePhone: json['storePhone'] as String?,
      currencySymbol: json['currencySymbol'] as String? ?? 'Rs.',
      defaultTaxRateBps: (json['defaultTaxRateBps'] as num?)?.toInt() ?? 0,
      allowNegativeStock: json['allowNegativeStock'] as bool? ?? false,
      themeMode: json['themeMode'] as String? ?? 'system',
      ean13Prefix: json['ean13Prefix'] as String? ?? '200',
      updatedAt: json['updatedAt'] as String,
    );

Map<String, dynamic> _$AppSettingsModelToJson(_AppSettingsModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'storeName': instance.storeName,
      'storeAddress': instance.storeAddress,
      'storePhone': instance.storePhone,
      'currencySymbol': instance.currencySymbol,
      'defaultTaxRateBps': instance.defaultTaxRateBps,
      'allowNegativeStock': instance.allowNegativeStock,
      'themeMode': instance.themeMode,
      'ean13Prefix': instance.ean13Prefix,
      'updatedAt': instance.updatedAt,
    };
