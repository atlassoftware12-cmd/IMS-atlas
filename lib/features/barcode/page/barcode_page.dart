import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/validators.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/barcode/bloc/barcode_bloc.dart';
import 'package:atlasims/features/barcode/bloc/barcode_event.dart';
import 'package:atlasims/features/barcode/bloc/barcode_state.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/barcode/widgets/barcode_preview_card.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum _BarcodeStudioMode {
  createNewProduct,
  assignExistingWithoutBarcode,
  printExistingBarcode,
}

/// Barcode Generator & Label Printing studio linked directly to SQLite products.
class BarcodePage extends StatefulWidget {
  const BarcodePage({super.key});

  @override
  State<BarcodePage> createState() => _BarcodePageState();
}

class _BarcodePageState extends State<BarcodePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController(text: '10');
  final _skuController = TextEditingController();

  _BarcodeStudioMode _mode = _BarcodeStudioMode.createNewProduct;
  int? _selectedCategoryId;
  int? _selectedExistingNoBarcodeId;
  int? _selectedExistingWithBarcodeId;

  @override
  void initState() {
    super.initState();
    context.read<BarcodeBloc>().add(const LoadBarcodeWorkspaceEvent());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _skuController.dispose();
    super.dispose();
  }

  void _onGenerate(BarcodeState state) {
    final settings = context.read<SettingsBloc>().state.settings;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final prefix = settings?.ean13Prefix ?? '200';
    final labelQty = int.tryParse(_quantityController.text.trim()) ?? 1;

    switch (_mode) {
      case _BarcodeStudioMode.createNewProduct:
        if (!(_formKey.currentState?.validate() ?? false)) return;
        final priceMinor =
            MoneyUtils.tryParseToMinorUnits(_priceController.text) ?? 0;
        final qty = int.tryParse(_quantityController.text.trim()) ?? 1;

        context.read<BarcodeBloc>().add(
          CreateProductAndGenerateBarcodeEvent(
            name: _nameController.text.trim(),
            sellingPriceMinor: priceMinor,
            stockQuantity: qty,
            labelQuantity: qty.clamp(1, 500),
            categoryId: _selectedCategoryId,
            sku: _skuController.text.trim().isEmpty
                ? null
                : _skuController.text.trim(),
            storeName: storeName,
            currencySymbol: currencySymbol,
            ean13Prefix: prefix,
          ),
        );
      case _BarcodeStudioMode.assignExistingWithoutBarcode:
        final productId = _selectedExistingNoBarcodeId;
        if (productId == null) {
          context.showErrorSnackBar(
            'Select a product without a barcode first.',
          );
          return;
        }
        context.read<BarcodeBloc>().add(
          GenerateForExistingProductEvent(
            productId: productId,
            labelQuantity: labelQty.clamp(1, 500),
            storeName: storeName,
            currencySymbol: currencySymbol,
            ean13Prefix: prefix,
          ),
        );
      case _BarcodeStudioMode.printExistingBarcode:
        final product = state.productsWithBarcode
            .where((p) => p.id == _selectedExistingWithBarcodeId)
            .firstOrNull;
        if (product == null) {
          context.showErrorSnackBar(
            'Select a product with an existing barcode.',
          );
          return;
        }
        context.read<BarcodeBloc>().add(
          PreviewExistingBarcodeEvent(
            product: product,
            labelQuantity: labelQty.clamp(1, 500),
            storeName: storeName,
            currencySymbol: currencySymbol,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Barcodes',
        subtitle: 'Create, assign and print barcode labels',
        actions: [
          IconButton(
            tooltip: 'Refresh catalog',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<BarcodeBloc>().add(
              const LoadBarcodeWorkspaceEvent(),
            ),
          ),
        ],
      ),
      body: BlocConsumer<BarcodeBloc, BarcodeState>(
        listener: (context, state) {
          if (state.successMessage != null) {
            context.showSuccessSnackBar(state.successMessage!);
            // Refresh ProductBloc so Products & POS immediately reflect new/updated barcodes.
            context.read<ProductBloc>().add(const LoadProductsEvent());
            context.read<BarcodeBloc>().add(const ClearBarcodeFeedbackEvent());
          } else if (state.errorMessage != null) {
            context.showErrorSnackBar(state.errorMessage!);
            context.read<BarcodeBloc>().add(const ClearBarcodeFeedbackEvent());
          }
        },
        builder: (context, state) {
          if (state.status == BarcodeStatus.loading &&
              state.categories.isEmpty) {
            return const LoadingWidget(message: 'Loading barcode workspace...');
          }

          if (_selectedCategoryId == null && state.categories.isNotEmpty) {
            _selectedCategoryId = state.categories.first.id;
          }

          final isBusy = state.status == BarcodeStatus.processing;

          return ListView(
            padding: pagePadding(context),
            children: [
              PageBody(
                maxWidth: AppSpace.formMaxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<_BarcodeStudioMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: _BarcodeStudioMode.createNewProduct,
                          label: Text('New product'),
                          icon: Icon(Icons.add_box_outlined),
                        ),
                        ButtonSegment(
                          value:
                              _BarcodeStudioMode.assignExistingWithoutBarcode,
                          label: Text('Assign'),
                          icon: Icon(Icons.link_outlined),
                        ),
                        ButtonSegment(
                          value: _BarcodeStudioMode.printExistingBarcode,
                          label: Text('Reprint'),
                          icon: Icon(Icons.print_outlined),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (selection) {
                        setState(() => _mode = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.xl - 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_mode !=
                                _BarcodeStudioMode.printExistingBarcode) ...[
                              Text(
                                'Barcode Format',
                                style: context.textTheme.labelLarge,
                              ),
                              const SizedBox(height: 8),
                              SegmentedButton<BarcodeFormatType>(
                                segments: const [
                                  ButtonSegment(
                                    value: BarcodeFormatType.ean13,
                                    label: Text('EAN-13'),
                                  ),
                                  ButtonSegment(
                                    value: BarcodeFormatType.code128,
                                    label: Text('Code 128'),
                                  ),
                                ],
                                selected: {state.format},
                                onSelectionChanged: (selection) {
                                  context.read<BarcodeBloc>().add(
                                    ChangeBarcodeFormatEvent(selection.first),
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (_mode == _BarcodeStudioMode.createNewProduct)
                              _buildNewProductForm(state)
                            else if (_mode ==
                                _BarcodeStudioMode.assignExistingWithoutBarcode)
                              _buildProductPicker(
                                products: state.productsWithoutBarcode,
                                selectedId: _selectedExistingNoBarcodeId,
                                emptyText:
                                    'All products already have barcodes assigned.',
                                labelText: 'Product Without Barcode',
                                onChanged: (id) => setState(
                                  () => _selectedExistingNoBarcodeId = id,
                                ),
                              )
                            else
                              _buildProductPicker(
                                products: state.productsWithBarcode,
                                selectedId: _selectedExistingWithBarcodeId,
                                emptyText:
                                    'No products have barcodes yet. Generate one first.',
                                labelText: 'Product With Existing Barcode',
                                onChanged: (id) => setState(
                                  () => _selectedExistingWithBarcodeId = id,
                                ),
                              ),
                            if (_mode !=
                                _BarcodeStudioMode.createNewProduct) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _quantityController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Number of Labels to Print',
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: isBusy
                                    ? null
                                    : () => _onGenerate(state),
                                child: Text(switch (_mode) {
                                  _BarcodeStudioMode.createNewProduct =>
                                    'Create product & barcode',
                                  _BarcodeStudioMode
                                      .assignExistingWithoutBarcode =>
                                    'Generate barcode',
                                  _BarcodeStudioMode.printExistingBarcode =>
                                    'Show label',
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (state.activeLabel != null) ...[
                      const SizedBox(height: 16),
                      BarcodePreviewCard(
                        label: state.activeLabel!,
                        isBusy: isBusy,
                        onQuantityChanged: (qty) => context
                            .read<BarcodeBloc>()
                            .add(UpdateLabelQuantityEvent(qty)),
                        onPrint: () => context.read<BarcodeBloc>().add(
                          const PrintBarcodeLabelsEvent(),
                        ),
                        onSavePdf: () => context.read<BarcodeBloc>().add(
                          const SaveBarcodePdfEvent(),
                        ),
                        onSaveImage: () => context.read<BarcodeBloc>().add(
                          const SaveBarcodeImageEvent(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNewProductForm(BarcodeState state) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Product Name *',
              hintText: 'e.g. Local Honey 250g',
            ),
            validator: (v) =>
                Validators.requiredField(v, fieldName: 'Product Name'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Product Price *',
                  ),
                  validator: (v) =>
                      Validators.nonNegativePrice(v, fieldName: 'Price'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity (Stock & Labels) *',
                  ),
                  validator: (v) =>
                      Validators.positiveInt(v, fieldName: 'Quantity'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue:
                      state.categories.any((c) => c.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final cat in state.categories)
                      DropdownMenuItem(value: cat.id, child: Text(cat.name)),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedCategoryId = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _skuController,
                  decoration: const InputDecoration(
                    labelText: 'SKU (auto if empty)',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductPicker({
    required List<ProductModel> products,
    required int? selectedId,
    required String emptyText,
    required String labelText,
    required ValueChanged<int?> onChanged,
  }) {
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(emptyText, style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    final validSelection = products.any((p) => p.id == selectedId)
        ? selectedId
        : products.first.id;
    if (validSelection != selectedId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onChanged(validSelection);
      });
    }

    return DropdownButtonFormField<int>(
      initialValue: validSelection,
      isExpanded: true,
      decoration: InputDecoration(labelText: labelText),
      items: [
        for (final product in products)
          DropdownMenuItem(
            value: product.id,
            child: Text(
              product.hasBarcode
                  ? '${product.name} (${product.barcode})'
                  : product.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
