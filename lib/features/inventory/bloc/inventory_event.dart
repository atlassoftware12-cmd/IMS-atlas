import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:equatable/equatable.dart';

sealed class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => [];
}

final class LoadInventoryEvent extends InventoryEvent {
  const LoadInventoryEvent({this.selectedProductId});

  final int? selectedProductId;

  @override
  List<Object?> get props => [selectedProductId];
}

final class FilterMovementsByProductEvent extends InventoryEvent {
  const FilterMovementsByProductEvent(this.productId);

  final int? productId;

  @override
  List<Object?> get props => [productId];
}

final class AdjustStockEvent extends InventoryEvent {
  const AdjustStockEvent({
    required this.productId,
    required this.adjustmentType,
    required this.quantity,
    required this.reason,
  });

  final int productId;
  final StockAdjustmentType adjustmentType;
  final int quantity;
  final String reason;

  @override
  List<Object?> get props => [productId, adjustmentType, quantity, reason];
}

final class ClearInventoryFeedbackEvent extends InventoryEvent {
  const ClearInventoryFeedbackEvent();
}
