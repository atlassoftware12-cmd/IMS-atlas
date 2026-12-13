import 'package:atlasims/features/inventory/bloc/inventory_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_state.dart';
import 'package:atlasims/features/inventory/repositories/inventory_repository.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages current stock overview, low/out-of-stock alerts, and audited stock movements.
class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  InventoryBloc({
    required this._inventoryRepository,
    required this._productRepository,
  }) : super(const InventoryState()) {
    on<LoadInventoryEvent>(_onLoadInventory);
    on<FilterMovementsByProductEvent>(_onFilterMovements);
    on<AdjustStockEvent>(_onAdjustStock);
    on<ClearInventoryFeedbackEvent>(_onClearFeedback);
  }

  final InventoryRepository _inventoryRepository;
  final ProductRepository _productRepository;

  Future<void> _onLoadInventory(
    LoadInventoryEvent event,
    Emitter<InventoryState> emit,
  ) async {
    emit(
      state.copyWith(
        status: InventoryStatus.loading,
        selectedProductId: event.selectedProductId,
        clearSelectedProduct: event.selectedProductId == null,
        clearFeedback: true,
      ),
    );
    await _reload(emit, productId: event.selectedProductId);
  }

  Future<void> _onFilterMovements(
    FilterMovementsByProductEvent event,
    Emitter<InventoryState> emit,
  ) async {
    final res = await _inventoryRepository.getStockMovements(
      productId: event.productId,
    );
    res.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (movements) => emit(
        state.copyWith(
          status: InventoryStatus.loaded,
          movements: movements,
          selectedProductId: event.productId,
          clearSelectedProduct: event.productId == null,
          clearFeedback: true,
        ),
      ),
    );
  }

  Future<void> _onAdjustStock(
    AdjustStockEvent event,
    Emitter<InventoryState> emit,
  ) async {
    emit(state.copyWith(status: InventoryStatus.adjusting, clearFeedback: true));
    final res = await _inventoryRepository.adjustStock(
      productId: event.productId,
      adjustmentType: event.adjustmentType,
      quantity: event.quantity,
      reason: event.reason,
    );

    await res.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: InventoryStatus.loaded,
            errorMessage: failure.message,
          ),
        );
      },
      (movement) async {
        await _reload(
          emit,
          productId: state.selectedProductId,
          actionMessage:
              'Updated "${movement.productName}": ${movement.previousQuantity} -> ${movement.newQuantity}',
        );
      },
    );
  }

  void _onClearFeedback(
    ClearInventoryFeedbackEvent event,
    Emitter<InventoryState> emit,
  ) {
    emit(state.copyWith(clearFeedback: true));
  }

  Future<void> _reload(
    Emitter<InventoryState> emit, {
    int? productId,
    String? actionMessage,
  }) async {
    final productsRes =
        await _productRepository.getProducts(const ProductFilter());
    final movementsRes =
        await _inventoryRepository.getStockMovements(productId: productId);

    productsRes.fold(
      (failure) => emit(
        state.copyWith(
          status: InventoryStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (products) {
        movementsRes.fold(
          (failure) => emit(
            state.copyWith(
              status: InventoryStatus.error,
              products: products,
              errorMessage: failure.message,
            ),
          ),
          (movements) => emit(
            state.copyWith(
              status: InventoryStatus.loaded,
              products: products,
              movements: movements,
              actionMessage: actionMessage,
            ),
          ),
        );
      },
    );
  }
}
