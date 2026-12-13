import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

/// Represents a single line item inside the active POS billing cart.
class CartItemModel extends Equatable {
  const CartItemModel({
    required this.product,
    required this.quantity,
  });

  final ProductModel product;
  final int quantity;

  int get productId => product.id!;
  int get unitPriceMinor => product.sellingPriceMinor;
  int get lineTotalMinor => unitPriceMinor * quantity;

  CartItemModel copyWith({
    ProductModel? product,
    int? quantity,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [product, quantity];
}
