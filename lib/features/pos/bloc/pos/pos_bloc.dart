import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_event.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_state.dart';
import 'package:atlasims/features/pos/model/cart_item_model.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/pos_repository.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages POS continuous scanning (with duplicate debounce), cart totals,
/// stock limits, and atomic checkout transactions.
class PosBloc extends Bloc<PosEvent, PosState> {
  PosBloc({
    required this._posRepository,
    required this._productRepository,
    DateTime Function()? nowProvider,
    this._scanDebounce = AppConstants.scanDebounceDuration,
  })  : _now = nowProvider ?? DateTime.now,
        super(const PosState()) {
    on<PosInitEvent>(_onInit);
    on<PosSearchProductsEvent>(_onSearchProducts);
    on<PosBarcodeScannedEvent>(_onBarcodeScanned);
    on<PosAddProductEvent>(_onAddProduct);
    on<PosUpdateQuantityEvent>(_onUpdateQuantity);
    on<PosRemoveCartItemEvent>(_onRemoveItem);
    on<PosUpdateDiscountEvent>(_onUpdateDiscount);
    on<PosUpdateTaxRateEvent>(_onUpdateTaxRate);
    on<PosClearCartEvent>(_onClearCart);
    on<PosCheckoutEvent>(_onCheckout);
    on<PosStartNewBillEvent>(_onStartNewBill);
    on<PosClearFeedbackEvent>(_onClearFeedback);
  }

  final PosRepository _posRepository;
  final ProductRepository _productRepository;
  final DateTime Function() _now;
  final Duration _scanDebounce;

  final Map<String, DateTime> _lastScanTimestamps = {};

  Future<void> _onInit(
    PosInitEvent event,
    Emitter<PosState> emit,
  ) async {
    emit(state.copyWith(taxRateBps: event.defaultTaxRateBps));
    await _loadSearchResults(emit, state.searchQuery);
  }

  Future<void> _onSearchProducts(
    PosSearchProductsEvent event,
    Emitter<PosState> emit,
  ) async {
    emit(state.copyWith(searchQuery: event.query, clearFeedback: true));
    await _loadSearchResults(emit, event.query);
  }

  Future<void> _onBarcodeScanned(
    PosBarcodeScannedEvent event,
    Emitter<PosState> emit,
  ) async {
    final barcode = event.rawBarcode.trim();
    if (barcode.isEmpty) return;

    if (event.fromCamera) {
      final now = _now();
      final lastScan = _lastScanTimestamps[barcode];
      if (lastScan != null && now.difference(lastScan) < _scanDebounce) {
        // Ignore rapid duplicate camera frames for the same barcode.
        return;
      }
      _lastScanTimestamps[barcode] = now;
    }

    final result = await _productRepository.getProductByBarcode(barcode);
    result.fold(
      (failure) {
        if (failure is NotFoundFailure) {
          emit(
            state.copyWith(
              unmatchedBarcode: barcode,
              errorMessage: 'No product found for barcode "$barcode".',
            ),
          );
        } else {
          emit(state.copyWith(errorMessage: failure.message));
        }
      },
      (product) => _addOrIncrementProduct(
        emit,
        product,
        allowNegativeStock: event.allowNegativeStock,
      ),
    );
  }

  void _onAddProduct(
    PosAddProductEvent event,
    Emitter<PosState> emit,
  ) {
    _addOrIncrementProduct(
      emit,
      event.product,
      allowNegativeStock: event.allowNegativeStock,
    );
  }

  void _onUpdateQuantity(
    PosUpdateQuantityEvent event,
    Emitter<PosState> emit,
  ) {
    final index =
        state.cartItems.indexWhere((i) => i.productId == event.productId);
    if (index == -1) return;

    if (event.quantity <= 0) {
      final updated = [...state.cartItems]..removeAt(index);
      emit(state.copyWith(cartItems: updated, clearFeedback: true));
      return;
    }

    final target = state.cartItems[index];
    if (!event.allowNegativeStock &&
        event.quantity > target.product.stockQuantity) {
      emit(
        state.copyWith(
          errorMessage:
              'Only ${target.product.stockQuantity} ${target.product.unit} available for "${target.product.name}".',
        ),
      );
      return;
    }

    final updated = [...state.cartItems];
    updated[index] = target.copyWith(quantity: event.quantity);
    emit(state.copyWith(cartItems: updated, clearFeedback: true));
  }

  void _onRemoveItem(
    PosRemoveCartItemEvent event,
    Emitter<PosState> emit,
  ) {
    final updated = state.cartItems
        .where((item) => item.productId != event.productId)
        .toList();
    emit(state.copyWith(cartItems: updated, clearFeedback: true));
  }

  void _onUpdateDiscount(
    PosUpdateDiscountEvent event,
    Emitter<PosState> emit,
  ) {
    final safeDiscount = event.discountMinor < 0 ? 0 : event.discountMinor;
    emit(state.copyWith(discountMinor: safeDiscount, clearFeedback: true));
  }

  void _onUpdateTaxRate(
    PosUpdateTaxRateEvent event,
    Emitter<PosState> emit,
  ) {
    final safeTax = event.taxRateBps < 0 ? 0 : event.taxRateBps;
    emit(state.copyWith(taxRateBps: safeTax, clearFeedback: true));
  }

  void _onClearCart(
    PosClearCartEvent event,
    Emitter<PosState> emit,
  ) {
    // Cancelling/clearing a bill never modifies database stock.
    emit(
      state.copyWith(
        status: PosStatus.ready,
        cartItems: const [],
        discountMinor: 0,
        clearFeedback: true,
        infoMessage: 'Bill cleared.',
      ),
    );
  }

  Future<void> _onCheckout(
    PosCheckoutEvent event,
    Emitter<PosState> emit,
  ) async {
    if (state.cartItems.isEmpty) {
      emit(state.copyWith(errorMessage: 'Add at least one item before checkout.'));
      return;
    }

    emit(state.copyWith(status: PosStatus.checkingOut, clearFeedback: true));

    final result = await _posRepository.checkout(
      CheckoutRequest(
        items: state.cartItems,
        discountMinor: state.effectiveDiscountMinor,
        taxRateBps: state.taxRateBps,
        paidMinor: event.paidMinor,
        paymentMethod: event.paymentMethod,
        allowNegativeStock: event.allowNegativeStock,
        customerName: event.customerName,
        customerId: event.customerId,
        notes: event.notes,
      ),
    );

    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: PosStatus.ready,
            errorMessage: failure.message,
          ),
        );
      },
      (sale) async {
        _lastScanTimestamps.clear();
        await _loadSearchResults(emit, state.searchQuery);
        emit(
          state.copyWith(
            status: PosStatus.checkoutSuccess,
            cartItems: const [],
            discountMinor: 0,
            completedSale: sale,
            infoMessage: 'Sale ${sale.invoiceNumber} completed.',
          ),
        );
      },
    );
  }

  void _onStartNewBill(
    PosStartNewBillEvent event,
    Emitter<PosState> emit,
  ) {
    emit(
      state.copyWith(
        status: PosStatus.ready,
        clearCompletedSale: true,
        clearFeedback: true,
      ),
    );
  }

  void _onClearFeedback(
    PosClearFeedbackEvent event,
    Emitter<PosState> emit,
  ) {
    emit(state.copyWith(clearFeedback: true));
  }

  void _addOrIncrementProduct(
    Emitter<PosState> emit,
    ProductModel product, {
    required bool allowNegativeStock,
  }) {
    if (product.id == null) return;

    final updated = [...state.cartItems];
    final existingIndex = updated.indexWhere((i) => i.productId == product.id);
    final currentQty = existingIndex >= 0 ? updated[existingIndex].quantity : 0;
    final nextQty = currentQty + 1;

    if (!allowNegativeStock && nextQty > product.stockQuantity) {
      emit(
        state.copyWith(
          errorMessage: product.stockQuantity <= 0
              ? '"${product.name}" is out of stock.'
              : 'Stock limit reached for "${product.name}" (${product.stockQuantity} ${product.unit} available).',
        ),
      );
      return;
    }

    if (existingIndex >= 0) {
      updated[existingIndex] = updated[existingIndex].copyWith(quantity: nextQty);
    } else {
      updated.add(CartItemModel(product: product, quantity: 1));
    }

    emit(
      state.copyWith(
        status: PosStatus.ready,
        cartItems: updated,
        infoMessage: 'Added ${product.name} (x$nextQty)',
      ),
    );
  }

  Future<void> _loadSearchResults(
    Emitter<PosState> emit,
    String query,
  ) async {
    final res = await _productRepository.getProducts(
      ProductFilter(searchQuery: query),
    );
    res.fold(
      (_) {},
      (products) => emit(state.copyWith(searchResults: products)),
    );
  }
}
