// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppSettingsModel {

 int get id; String get storeName; String? get storeAddress; String? get storePhone; String get currencySymbol; int get defaultTaxRateBps; bool get allowNegativeStock; String get themeMode; String get ean13Prefix; String get updatedAt;
/// Create a copy of AppSettingsModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsModelCopyWith<AppSettingsModel> get copyWith => _$AppSettingsModelCopyWithImpl<AppSettingsModel>(this as AppSettingsModel, _$identity);

  /// Serializes this AppSettingsModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettingsModel&&(identical(other.id, id) || other.id == id)&&(identical(other.storeName, storeName) || other.storeName == storeName)&&(identical(other.storeAddress, storeAddress) || other.storeAddress == storeAddress)&&(identical(other.storePhone, storePhone) || other.storePhone == storePhone)&&(identical(other.currencySymbol, currencySymbol) || other.currencySymbol == currencySymbol)&&(identical(other.defaultTaxRateBps, defaultTaxRateBps) || other.defaultTaxRateBps == defaultTaxRateBps)&&(identical(other.allowNegativeStock, allowNegativeStock) || other.allowNegativeStock == allowNegativeStock)&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.ean13Prefix, ean13Prefix) || other.ean13Prefix == ean13Prefix)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,storeName,storeAddress,storePhone,currencySymbol,defaultTaxRateBps,allowNegativeStock,themeMode,ean13Prefix,updatedAt);

@override
String toString() {
  return 'AppSettingsModel(id: $id, storeName: $storeName, storeAddress: $storeAddress, storePhone: $storePhone, currencySymbol: $currencySymbol, defaultTaxRateBps: $defaultTaxRateBps, allowNegativeStock: $allowNegativeStock, themeMode: $themeMode, ean13Prefix: $ean13Prefix, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $AppSettingsModelCopyWith<$Res>  {
  factory $AppSettingsModelCopyWith(AppSettingsModel value, $Res Function(AppSettingsModel) _then) = _$AppSettingsModelCopyWithImpl;
@useResult
$Res call({
 int id, String storeName, String? storeAddress, String? storePhone, String currencySymbol, int defaultTaxRateBps, bool allowNegativeStock, String themeMode, String ean13Prefix, String updatedAt
});




}
/// @nodoc
class _$AppSettingsModelCopyWithImpl<$Res>
    implements $AppSettingsModelCopyWith<$Res> {
  _$AppSettingsModelCopyWithImpl(this._self, this._then);

  final AppSettingsModel _self;
  final $Res Function(AppSettingsModel) _then;

/// Create a copy of AppSettingsModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? storeName = null,Object? storeAddress = freezed,Object? storePhone = freezed,Object? currencySymbol = null,Object? defaultTaxRateBps = null,Object? allowNegativeStock = null,Object? themeMode = null,Object? ean13Prefix = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,storeAddress: freezed == storeAddress ? _self.storeAddress : storeAddress // ignore: cast_nullable_to_non_nullable
as String?,storePhone: freezed == storePhone ? _self.storePhone : storePhone // ignore: cast_nullable_to_non_nullable
as String?,currencySymbol: null == currencySymbol ? _self.currencySymbol : currencySymbol // ignore: cast_nullable_to_non_nullable
as String,defaultTaxRateBps: null == defaultTaxRateBps ? _self.defaultTaxRateBps : defaultTaxRateBps // ignore: cast_nullable_to_non_nullable
as int,allowNegativeStock: null == allowNegativeStock ? _self.allowNegativeStock : allowNegativeStock // ignore: cast_nullable_to_non_nullable
as bool,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,ean13Prefix: null == ean13Prefix ? _self.ean13Prefix : ean13Prefix // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettingsModel].
extension AppSettingsModelPatterns on AppSettingsModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettingsModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettingsModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettingsModel value)  $default,){
final _that = this;
switch (_that) {
case _AppSettingsModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettingsModel value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettingsModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String storeName,  String? storeAddress,  String? storePhone,  String currencySymbol,  int defaultTaxRateBps,  bool allowNegativeStock,  String themeMode,  String ean13Prefix,  String updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettingsModel() when $default != null:
return $default(_that.id,_that.storeName,_that.storeAddress,_that.storePhone,_that.currencySymbol,_that.defaultTaxRateBps,_that.allowNegativeStock,_that.themeMode,_that.ean13Prefix,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String storeName,  String? storeAddress,  String? storePhone,  String currencySymbol,  int defaultTaxRateBps,  bool allowNegativeStock,  String themeMode,  String ean13Prefix,  String updatedAt)  $default,) {final _that = this;
switch (_that) {
case _AppSettingsModel():
return $default(_that.id,_that.storeName,_that.storeAddress,_that.storePhone,_that.currencySymbol,_that.defaultTaxRateBps,_that.allowNegativeStock,_that.themeMode,_that.ean13Prefix,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String storeName,  String? storeAddress,  String? storePhone,  String currencySymbol,  int defaultTaxRateBps,  bool allowNegativeStock,  String themeMode,  String ean13Prefix,  String updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _AppSettingsModel() when $default != null:
return $default(_that.id,_that.storeName,_that.storeAddress,_that.storePhone,_that.currencySymbol,_that.defaultTaxRateBps,_that.allowNegativeStock,_that.themeMode,_that.ean13Prefix,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppSettingsModel implements AppSettingsModel {
  const _AppSettingsModel({this.id = 1, this.storeName = 'ATLAS STORE', this.storeAddress, this.storePhone, this.currencySymbol = 'Rs.', this.defaultTaxRateBps = 0, this.allowNegativeStock = false, this.themeMode = 'system', this.ean13Prefix = '200', required this.updatedAt});
  factory _AppSettingsModel.fromJson(Map<String, dynamic> json) => _$AppSettingsModelFromJson(json);

@override@JsonKey() final  int id;
@override@JsonKey() final  String storeName;
@override final  String? storeAddress;
@override final  String? storePhone;
@override@JsonKey() final  String currencySymbol;
@override@JsonKey() final  int defaultTaxRateBps;
@override@JsonKey() final  bool allowNegativeStock;
@override@JsonKey() final  String themeMode;
@override@JsonKey() final  String ean13Prefix;
@override final  String updatedAt;

/// Create a copy of AppSettingsModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsModelCopyWith<_AppSettingsModel> get copyWith => __$AppSettingsModelCopyWithImpl<_AppSettingsModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppSettingsModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettingsModel&&(identical(other.id, id) || other.id == id)&&(identical(other.storeName, storeName) || other.storeName == storeName)&&(identical(other.storeAddress, storeAddress) || other.storeAddress == storeAddress)&&(identical(other.storePhone, storePhone) || other.storePhone == storePhone)&&(identical(other.currencySymbol, currencySymbol) || other.currencySymbol == currencySymbol)&&(identical(other.defaultTaxRateBps, defaultTaxRateBps) || other.defaultTaxRateBps == defaultTaxRateBps)&&(identical(other.allowNegativeStock, allowNegativeStock) || other.allowNegativeStock == allowNegativeStock)&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.ean13Prefix, ean13Prefix) || other.ean13Prefix == ean13Prefix)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,storeName,storeAddress,storePhone,currencySymbol,defaultTaxRateBps,allowNegativeStock,themeMode,ean13Prefix,updatedAt);

@override
String toString() {
  return 'AppSettingsModel(id: $id, storeName: $storeName, storeAddress: $storeAddress, storePhone: $storePhone, currencySymbol: $currencySymbol, defaultTaxRateBps: $defaultTaxRateBps, allowNegativeStock: $allowNegativeStock, themeMode: $themeMode, ean13Prefix: $ean13Prefix, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsModelCopyWith<$Res> implements $AppSettingsModelCopyWith<$Res> {
  factory _$AppSettingsModelCopyWith(_AppSettingsModel value, $Res Function(_AppSettingsModel) _then) = __$AppSettingsModelCopyWithImpl;
@override @useResult
$Res call({
 int id, String storeName, String? storeAddress, String? storePhone, String currencySymbol, int defaultTaxRateBps, bool allowNegativeStock, String themeMode, String ean13Prefix, String updatedAt
});




}
/// @nodoc
class __$AppSettingsModelCopyWithImpl<$Res>
    implements _$AppSettingsModelCopyWith<$Res> {
  __$AppSettingsModelCopyWithImpl(this._self, this._then);

  final _AppSettingsModel _self;
  final $Res Function(_AppSettingsModel) _then;

/// Create a copy of AppSettingsModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? storeName = null,Object? storeAddress = freezed,Object? storePhone = freezed,Object? currencySymbol = null,Object? defaultTaxRateBps = null,Object? allowNegativeStock = null,Object? themeMode = null,Object? ean13Prefix = null,Object? updatedAt = null,}) {
  return _then(_AppSettingsModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,storeAddress: freezed == storeAddress ? _self.storeAddress : storeAddress // ignore: cast_nullable_to_non_nullable
as String?,storePhone: freezed == storePhone ? _self.storePhone : storePhone // ignore: cast_nullable_to_non_nullable
as String?,currencySymbol: null == currencySymbol ? _self.currencySymbol : currencySymbol // ignore: cast_nullable_to_non_nullable
as String,defaultTaxRateBps: null == defaultTaxRateBps ? _self.defaultTaxRateBps : defaultTaxRateBps // ignore: cast_nullable_to_non_nullable
as int,allowNegativeStock: null == allowNegativeStock ? _self.allowNegativeStock : allowNegativeStock // ignore: cast_nullable_to_non_nullable
as bool,themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as String,ean13Prefix: null == ean13Prefix ? _self.ean13Prefix : ean13Prefix // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
