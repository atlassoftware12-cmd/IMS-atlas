import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/barcode/bloc/barcode_event.dart';
import 'package:atlasims/features/barcode/bloc/barcode_state.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/barcode/repositories/barcode_repository.dart';
import 'package:atlasims/features/barcode/repositories/label_export_service.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages barcode generation, linking to products, preview, and label export.
class BarcodeBloc extends Bloc<BarcodeEvent, BarcodeState> {
  BarcodeBloc({
    required this._barcodeRepository,
    required this._productRepository,
    required this._labelExportService,
  }) : super(const BarcodeState()) {
    on<LoadBarcodeWorkspaceEvent>(_onLoadWorkspace);
    on<ChangeBarcodeFormatEvent>(_onChangeFormat);
    on<GenerateForExistingProductEvent>(_onGenerateForExisting);
    on<CreateProductAndGenerateBarcodeEvent>(_onCreateAndGenerate);
    on<PreviewExistingBarcodeEvent>(_onPreviewExisting);
    on<UpdateLabelQuantityEvent>(_onUpdateLabelQuantity);
    on<PrintBarcodeLabelsEvent>(_onPrintLabels);
    on<SaveBarcodePdfEvent>(_onSavePdf);
    on<SaveBarcodeImageEvent>(_onSaveImage);
    on<ClearBarcodeFeedbackEvent>(_onClearFeedback);
  }

  final BarcodeRepository _barcodeRepository;
  final ProductRepository _productRepository;
  final LabelExportService _labelExportService;

  Future<void> _onLoadWorkspace(
    LoadBarcodeWorkspaceEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    emit(state.copyWith(status: BarcodeStatus.loading, clearMessages: true));
    await _reloadLists(emit);
  }

  void _onChangeFormat(
    ChangeBarcodeFormatEvent event,
    Emitter<BarcodeState> emit,
  ) {
    emit(state.copyWith(format: event.format, clearMessages: true));
  }

  Future<void> _onGenerateForExisting(
    GenerateForExistingProductEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    emit(state.copyWith(status: BarcodeStatus.processing, clearMessages: true));
    final result = await _barcodeRepository.assignBarcodeToExistingProduct(
      productId: event.productId,
      format: state.format,
      ean13Prefix: event.ean13Prefix,
    );

    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: BarcodeStatus.ready,
            errorMessage: failure.message,
          ),
        );
      },
      (product) async {
        final label = _toLabelData(
          product: product,
          storeName: event.storeName,
          currencySymbol: event.currencySymbol,
          quantity: event.labelQuantity,
        );
        await _reloadLists(
          emit,
          linkedProduct: product,
          activeLabel: label,
          successMessage:
              'Generated barcode ${product.barcode} for "${product.name}".',
        );
      },
    );
  }

  Future<void> _onCreateAndGenerate(
    CreateProductAndGenerateBarcodeEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    emit(state.copyWith(status: BarcodeStatus.processing, clearMessages: true));
    final result = await _barcodeRepository.createProductWithGeneratedBarcode(
      name: event.name,
      sellingPriceMinor: event.sellingPriceMinor,
      stockQuantity: event.stockQuantity,
      categoryId: event.categoryId,
      sku: event.sku,
      format: state.format,
      ean13Prefix: event.ean13Prefix,
    );

    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            status: BarcodeStatus.ready,
            errorMessage: failure.message,
          ),
        );
      },
      (product) async {
        final label = _toLabelData(
          product: product,
          storeName: event.storeName,
          currencySymbol: event.currencySymbol,
          quantity: event.labelQuantity,
        );
        await _reloadLists(
          emit,
          linkedProduct: product,
          activeLabel: label,
          successMessage:
              'Created "${product.name}" with barcode ${product.barcode}.',
        );
      },
    );
  }

  void _onPreviewExisting(
    PreviewExistingBarcodeEvent event,
    Emitter<BarcodeState> emit,
  ) {
    if (!event.product.hasBarcode) {
      emit(
        state.copyWith(
          errorMessage: 'Selected product does not have a barcode yet.',
        ),
      );
      return;
    }

    final label = _toLabelData(
      product: event.product,
      storeName: event.storeName,
      currencySymbol: event.currencySymbol,
      quantity: event.labelQuantity,
    );
    emit(
      state.copyWith(
        status: BarcodeStatus.ready,
        linkedProduct: event.product,
        activeLabel: label,
        clearMessages: true,
      ),
    );
  }

  void _onUpdateLabelQuantity(
    UpdateLabelQuantityEvent event,
    Emitter<BarcodeState> emit,
  ) {
    final current = state.activeLabel;
    if (current == null) return;
    final clamped = event.quantity.clamp(1, 500);
    emit(state.copyWith(activeLabel: current.copyWith(quantity: clamped)));
  }

  Future<void> _onPrintLabels(
    PrintBarcodeLabelsEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    final label = state.activeLabel;
    if (label == null) return;
    emit(state.copyWith(status: BarcodeStatus.processing, clearMessages: true));
    try {
      await _labelExportService.printLabels(label);
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          successMessage: 'Sent ${label.quantity} label(s) to printer.',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          errorMessage: 'Printing failed: $error',
        ),
      );
    }
  }

  Future<void> _onSavePdf(
    SaveBarcodePdfEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    final label = state.activeLabel;
    if (label == null) return;
    emit(state.copyWith(status: BarcodeStatus.processing, clearMessages: true));
    try {
      final path = await _labelExportService.savePdfFile(label);
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          successMessage: 'Saved ${label.quantity}-label PDF to $path',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          errorMessage: 'Failed to export PDF: $error',
        ),
      );
    }
  }

  Future<void> _onSaveImage(
    SaveBarcodeImageEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    final label = state.activeLabel;
    if (label == null) return;
    emit(state.copyWith(status: BarcodeStatus.processing, clearMessages: true));
    try {
      final path = await _labelExportService.saveImageFile(label);
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          successMessage: 'Saved label PNG image to $path',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: BarcodeStatus.ready,
          errorMessage: 'Failed to export image: $error',
        ),
      );
    }
  }

  void _onClearFeedback(
    ClearBarcodeFeedbackEvent event,
    Emitter<BarcodeState> emit,
  ) {
    emit(state.copyWith(clearMessages: true));
  }

  Future<void> _reloadLists(
    Emitter<BarcodeState> emit, {
    ProductModel? linkedProduct,
    BarcodeLabelData? activeLabel,
    String? successMessage,
  }) async {
    final productsRes =
        await _productRepository.getProducts(const ProductFilter());
    final categoriesRes = await _productRepository.getCategories();

    final categories = categoriesRes.getOrElse(() => state.categories);

    productsRes.fold(
      (failure) => emit(
        state.copyWith(
          status: BarcodeStatus.error,
          categories: categories,
          errorMessage: failure.message,
        ),
      ),
      (allProducts) {
        final withoutBarcode =
            allProducts.where((p) => !p.hasBarcode).toList();
        final withBarcode = allProducts.where((p) => p.hasBarcode).toList();
        emit(
          state.copyWith(
            status: BarcodeStatus.ready,
            productsWithoutBarcode: withoutBarcode,
            productsWithBarcode: withBarcode,
            categories: categories,
            linkedProduct: linkedProduct,
            activeLabel: activeLabel,
            successMessage: successMessage,
          ),
        );
      },
    );
  }

  BarcodeLabelData _toLabelData({
    required ProductModel product,
    required String storeName,
    required String currencySymbol,
    required int quantity,
  }) {
    return BarcodeLabelData(
      storeName: storeName,
      productName: product.name,
      priceText: MoneyUtils.format(
        product.sellingPriceMinor,
        currencySymbol: currencySymbol,
      ),
      barcodeValue: product.barcode!,
      format: BarcodeFormatType.fromStorage(product.barcodeFormat),
      quantity: quantity.clamp(1, 500),
      sku: product.sku,
    );
  }
}
