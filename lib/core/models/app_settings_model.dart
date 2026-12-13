import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_settings_model.freezed.dart';
part 'app_settings_model.g.dart';

/// Persistent store & POS configuration backed by SQLite `settings` table
/// and mirrored to local preferences where needed.
@freezed
abstract class AppSettingsModel with _$AppSettingsModel {
  const factory AppSettingsModel({
    @Default(1) int id,
    @Default('ATLAS STORE') String storeName,
    String? storeAddress,
    String? storePhone,
    @Default('Rs.') String currencySymbol,
    @Default(0) int defaultTaxRateBps,
    @Default(false) bool allowNegativeStock,
    @Default('system') String themeMode,
    @Default('200') String ean13Prefix,
    required String updatedAt,
  }) = _AppSettingsModel;

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) =>
      _$AppSettingsModelFromJson(json);
}
