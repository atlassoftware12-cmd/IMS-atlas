import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:equatable/equatable.dart';

enum InventoryStatus { initial, loading, loaded, adjusting, error }

class InventoryState extends Equatable {
  const InventoryState({
    this.status = InventoryStatus.initial,
    this.products = const [],
    this.movements = const [],
    this.selectedProductId,
    this.actionMessage,
    this.errorMessage,
  });

  final InventoryStatus status;
  final List<ProductModel> products;
  final List<StockMovementModel> movements;
  final int? selectedProductId;
  final String? actionMessage;
  final String? errorMessage;

  List<ProductModel> get lowStockProducts =>
      products.where((p) => p.isLowStock).toList();

  List<ProductModel> get outOfStockProducts =>
      products.where((p) => p.isOutOfStock).toList();

  int get totalStockUnits =>
      products.fold<int>(0, (sum, p) => sum + p.stockQuantity);

  InventoryState copyWith({
    InventoryStatus? status,
    List<ProductModel>? products,
    List<StockMovementModel>? movements,
    int? selectedProductId,
    bool clearSelectedProduct = false,
    String? actionMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return InventoryState(
      status: status ?? this.status,
      products: products ?? this.products,
      movements: movements ?? this.movements,
      selectedProductId: clearSelectedProduct
          ? null
          : (selectedProductId ?? this.selectedProductId),
      actionMessage: clearFeedback ? null : actionMessage,
      errorMessage: clearFeedback ? null : errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        products,
        movements,
        selectedProductId,
        actionMessage,
        errorMessage,
      ];
}
