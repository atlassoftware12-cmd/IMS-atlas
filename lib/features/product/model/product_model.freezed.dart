// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProductModel {

 int? get id; String get name; String? get sku; String? get barcode; String? get barcodeFormat; int? get categoryId; String? get categoryName; String? get brand; int get purchasePriceMinor; int get sellingPriceMinor; int get stockQuantity; int get minStockLevel; String get unit; String? get description; bool get isActive; String get createdAt; String get updatedAt;
/// Create a copy of ProductModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductModelCopyWith<ProductModel> get copyWith => _$ProductModelCopyWithImpl<ProductModel>(this as ProductModel, _$identity);

  /// Serializes this ProductModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sku, sku) || other.sku == sku)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.barcodeFormat, barcodeFormat) || other.barcodeFormat == barcodeFormat)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.categoryName, categoryName) || other.categoryName == categoryName)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.purchasePriceMinor, purchasePriceMinor) || other.purchasePriceMinor == purchasePriceMinor)&&(identical(other.sellingPriceMinor, sellingPriceMinor) || other.sellingPriceMinor == sellingPriceMinor)&&(identical(other.stockQuantity, stockQuantity) || other.stockQuantity == stockQuantity)&&(identical(other.minStockLevel, minStockLevel) || other.minStockLevel == minStockLevel)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,sku,barcode,barcodeFormat,categoryId,categoryName,brand,purchasePriceMinor,sellingPriceMinor,stockQuantity,minStockLevel,unit,description,isActive,createdAt,updatedAt);

@override
String toString() {
  return 'ProductModel(id: $id, name: $name, sku: $sku, barcode: $barcode, barcodeFormat: $barcodeFormat, categoryId: $categoryId, categoryName: $categoryName, brand: $brand, purchasePriceMinor: $purchasePriceMinor, sellingPriceMinor: $sellingPriceMinor, stockQuantity: $stockQuantity, minStockLevel: $minStockLevel, unit: $unit, description: $description, isActive: $isActive, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $ProductModelCopyWith<$Res>  {
  factory $ProductModelCopyWith(ProductModel value, $Res Function(ProductModel) _then) = _$ProductModelCopyWithImpl;
@useResult
$Res call({
 int? id, String name, String? sku, String? barcode, String? barcodeFormat, int? categoryId, String? categoryName, String? brand, int purchasePriceMinor, int sellingPriceMinor, int stockQuantity, int minStockLevel, String unit, String? description, bool isActive, String createdAt, String updatedAt
});




}
/// @nodoc
class _$ProductModelCopyWithImpl<$Res>
    implements $ProductModelCopyWith<$Res> {
  _$ProductModelCopyWithImpl(this._self, this._then);

  final ProductModel _self;
  final $Res Function(ProductModel) _then;

/// Create a copy of ProductModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? sku = freezed,Object? barcode = freezed,Object? barcodeFormat = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? brand = freezed,Object? purchasePriceMinor = null,Object? sellingPriceMinor = null,Object? stockQuantity = null,Object? minStockLevel = null,Object? unit = null,Object? description = freezed,Object? isActive = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,barcodeFormat: freezed == barcodeFormat ? _self.barcodeFormat : barcodeFormat // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,purchasePriceMinor: null == purchasePriceMinor ? _self.purchasePriceMinor : purchasePriceMinor // ignore: cast_nullable_to_non_nullable
as int,sellingPriceMinor: null == sellingPriceMinor ? _self.sellingPriceMinor : sellingPriceMinor // ignore: cast_nullable_to_non_nullable
as int,stockQuantity: null == stockQuantity ? _self.stockQuantity : stockQuantity // ignore: cast_nullable_to_non_nullable
as int,minStockLevel: null == minStockLevel ? _self.minStockLevel : minStockLevel // ignore: cast_nullable_to_non_nullable
as int,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductModel].
extension ProductModelPatterns on ProductModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductModel value)  $default,){
final _that = this;
switch (_that) {
case _ProductModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductModel value)?  $default,){
final _that = this;
switch (_that) {
case _ProductModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String name,  String? sku,  String? barcode,  String? barcodeFormat,  int? categoryId,  String? categoryName,  String? brand,  int purchasePriceMinor,  int sellingPriceMinor,  int stockQuantity,  int minStockLevel,  String unit,  String? description,  bool isActive,  String createdAt,  String updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductModel() when $default != null:
return $default(_that.id,_that.name,_that.sku,_that.barcode,_that.barcodeFormat,_that.categoryId,_that.categoryName,_that.brand,_that.purchasePriceMinor,_that.sellingPriceMinor,_that.stockQuantity,_that.minStockLevel,_that.unit,_that.description,_that.isActive,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String name,  String? sku,  String? barcode,  String? barcodeFormat,  int? categoryId,  String? categoryName,  String? brand,  int purchasePriceMinor,  int sellingPriceMinor,  int stockQuantity,  int minStockLevel,  String unit,  String? description,  bool isActive,  String createdAt,  String updatedAt)  $default,) {final _that = this;
switch (_that) {
case _ProductModel():
return $default(_that.id,_that.name,_that.sku,_that.barcode,_that.barcodeFormat,_that.categoryId,_that.categoryName,_that.brand,_that.purchasePriceMinor,_that.sellingPriceMinor,_that.stockQuantity,_that.minStockLevel,_that.unit,_that.description,_that.isActive,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String name,  String? sku,  String? barcode,  String? barcodeFormat,  int? categoryId,  String? categoryName,  String? brand,  int purchasePriceMinor,  int sellingPriceMinor,  int stockQuantity,  int minStockLevel,  String unit,  String? description,  bool isActive,  String createdAt,  String updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _ProductModel() when $default != null:
return $default(_that.id,_that.name,_that.sku,_that.barcode,_that.barcodeFormat,_that.categoryId,_that.categoryName,_that.brand,_that.purchasePriceMinor,_that.sellingPriceMinor,_that.stockQuantity,_that.minStockLevel,_that.unit,_that.description,_that.isActive,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProductModel extends ProductModel {
  const _ProductModel({this.id, required this.name, this.sku, this.barcode, this.barcodeFormat, this.categoryId, this.categoryName, this.brand, this.purchasePriceMinor = 0, this.sellingPriceMinor = 0, this.stockQuantity = 0, this.minStockLevel = 5, this.unit = 'pcs', this.description, this.isActive = true, required this.createdAt, required this.updatedAt}): super._();
  factory _ProductModel.fromJson(Map<String, dynamic> json) => _$ProductModelFromJson(json);

@override final  int? id;
@override final  String name;
@override final  String? sku;
@override final  String? barcode;
@override final  String? barcodeFormat;
@override final  int? categoryId;
@override final  String? categoryName;
@override final  String? brand;
@override@JsonKey() final  int purchasePriceMinor;
@override@JsonKey() final  int sellingPriceMinor;
@override@JsonKey() final  int stockQuantity;
@override@JsonKey() final  int minStockLevel;
@override@JsonKey() final  String unit;
@override final  String? description;
@override@JsonKey() final  bool isActive;
@override final  String createdAt;
@override final  String updatedAt;

/// Create a copy of ProductModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductModelCopyWith<_ProductModel> get copyWith => __$ProductModelCopyWithImpl<_ProductModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProductModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sku, sku) || other.sku == sku)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.barcodeFormat, barcodeFormat) || other.barcodeFormat == barcodeFormat)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.categoryName, categoryName) || other.categoryName == categoryName)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.purchasePriceMinor, purchasePriceMinor) || other.purchasePriceMinor == purchasePriceMinor)&&(identical(other.sellingPriceMinor, sellingPriceMinor) || other.sellingPriceMinor == sellingPriceMinor)&&(identical(other.stockQuantity, stockQuantity) || other.stockQuantity == stockQuantity)&&(identical(other.minStockLevel, minStockLevel) || other.minStockLevel == minStockLevel)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,sku,barcode,barcodeFormat,categoryId,categoryName,brand,purchasePriceMinor,sellingPriceMinor,stockQuantity,minStockLevel,unit,description,isActive,createdAt,updatedAt);

@override
String toString() {
  return 'ProductModel(id: $id, name: $name, sku: $sku, barcode: $barcode, barcodeFormat: $barcodeFormat, categoryId: $categoryId, categoryName: $categoryName, brand: $brand, purchasePriceMinor: $purchasePriceMinor, sellingPriceMinor: $sellingPriceMinor, stockQuantity: $stockQuantity, minStockLevel: $minStockLevel, unit: $unit, description: $description, isActive: $isActive, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$ProductModelCopyWith<$Res> implements $ProductModelCopyWith<$Res> {
  factory _$ProductModelCopyWith(_ProductModel value, $Res Function(_ProductModel) _then) = __$ProductModelCopyWithImpl;
@override @useResult
$Res call({
 int? id, String name, String? sku, String? barcode, String? barcodeFormat, int? categoryId, String? categoryName, String? brand, int purchasePriceMinor, int sellingPriceMinor, int stockQuantity, int minStockLevel, String unit, String? description, bool isActive, String createdAt, String updatedAt
});




}
/// @nodoc
class __$ProductModelCopyWithImpl<$Res>
    implements _$ProductModelCopyWith<$Res> {
  __$ProductModelCopyWithImpl(this._self, this._then);

  final _ProductModel _self;
  final $Res Function(_ProductModel) _then;

/// Create a copy of ProductModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? sku = freezed,Object? barcode = freezed,Object? barcodeFormat = freezed,Object? categoryId = freezed,Object? categoryName = freezed,Object? brand = freezed,Object? purchasePriceMinor = null,Object? sellingPriceMinor = null,Object? stockQuantity = null,Object? minStockLevel = null,Object? unit = null,Object? description = freezed,Object? isActive = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_ProductModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,barcodeFormat: freezed == barcodeFormat ? _self.barcodeFormat : barcodeFormat // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,purchasePriceMinor: null == purchasePriceMinor ? _self.purchasePriceMinor : purchasePriceMinor // ignore: cast_nullable_to_non_nullable
as int,sellingPriceMinor: null == sellingPriceMinor ? _self.sellingPriceMinor : sellingPriceMinor // ignore: cast_nullable_to_non_nullable
as int,stockQuantity: null == stockQuantity ? _self.stockQuantity : stockQuantity // ignore: cast_nullable_to_non_nullable
as int,minStockLevel: null == minStockLevel ? _self.minStockLevel : minStockLevel // ignore: cast_nullable_to_non_nullable
as int,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
