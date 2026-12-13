import 'package:equatable/equatable.dart';

enum StockAdjustmentType {
  restock('Stock Increase', 'RESTOCK'),
  decrease('Stock Decrease', 'DECREASE'),
  setExact('Exact Stocktake', 'ADJUSTMENT'),
  damage('Damage / Loss', 'DAMAGE'),
  customerReturn('Customer Return', 'RETURN');

  const StockAdjustmentType(this.label, this.transactionType);
  final String label;
  final String transactionType;
}

/// Immutable audit record from the SQLite `stock_movements` table.
class StockMovementModel extends Equatable {
  const StockMovementModel({
    this.id,
    required this.productId,
    this.productName,
    required this.previousQuantity,
    required this.newQuantity,
    required this.quantityChanged,
    required this.transactionType,
    required this.reason,
    this.referenceId,
    required this.createdAt,
  });

  final int? id;
  final int productId;
  final String? productName;
  final int previousQuantity;
  final int newQuantity;
  final int quantityChanged;
  final String transactionType;
  final String reason;
  final String? referenceId;
  final String createdAt;

  factory StockMovementModel.fromMap(Map<String, dynamic> map) {
    return StockMovementModel(
      id: map['id'] as int?,
      productId: (map['product_id'] as num).toInt(),
      productName: map['product_name'] as String?,
      previousQuantity: (map['previous_quantity'] as num).toInt(),
      newQuantity: (map['new_quantity'] as num).toInt(),
      quantityChanged: (map['quantity_changed'] as num).toInt(),
      transactionType: map['transaction_type'] as String,
      reason: map['reason'] as String,
      referenceId: map['reference_id'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        productName,
        previousQuantity,
        newQuantity,
        quantityChanged,
        transactionType,
        reason,
        referenceId,
        createdAt,
      ];
}
