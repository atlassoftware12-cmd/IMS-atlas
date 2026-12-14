import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/validators.dart';
import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:atlasims/core/widgets/single_input_dialog.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Add or Edit Product screen with barcode scanner integration & validation.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.productId, this.initialBarcode});

  final int? productId;
  final String? initialBarcode;

  bool get isEditing => productId != null;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _brandController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _minStockController = TextEditingController(text: '5');
  final _descriptionController = TextEditingController();

  int? _selectedCategoryId;
  String _selectedUnit = 'pcs';
  String? _barcodeFormat;
  bool _hydrated = false;
  ProductModel? _originalProduct;

  static const List<String> _units = [
    'pcs',
    'kg',
    'g',
    'ltr',
    'ml',
    'pack',
    'box',
    'dozen',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialBarcode != null && widget.initialBarcode!.isNotEmpty) {
      _barcodeController.text = widget.initialBarcode!;
      _barcodeFormat = 'SCANNED';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _barcodeController.dispose();
    _brandController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _hydrateForEdit(ProductState state) {
    if (_hydrated) return;
    if (widget.isEditing) {
      final product = state.products
          .where((p) => p.id == widget.productId)
          .firstOrNull;
      if (product == null) return;
      _originalProduct = product;
      _nameController.text = product.name;
      _skuController.text = product.sku ?? '';
      _barcodeController.text = product.barcode ?? '';
      _barcodeFormat = product.barcodeFormat;
      _brandController.text = product.brand ?? '';
      _purchasePriceController.text = MoneyUtils.toMajorUnits(
        product.purchasePriceMinor,
      ).toString();
      _sellingPriceController.text = MoneyUtils.toMajorUnits(
        product.sellingPriceMinor,
      ).toString();
      _stockController.text = product.stockQuantity.toString();
      _minStockController.text = product.minStockLevel.toString();
      _descriptionController.text = product.description ?? '';
      _selectedCategoryId = product.categoryId;
      _selectedUnit = _units.contains(product.unit) ? product.unit : 'pcs';
      _hydrated = true;
    } else if (state.categories.isNotEmpty) {
      _selectedCategoryId ??= state.categories.first.id;
      _hydrated = true;
    }
  }

  Future<void> _scanBarcode() async {
    final code = await showSingleBarcodeScannerSheet(
      context,
      title: 'Scan Existing Product Barcode',
    );
    if (code != null && mounted) {
      setState(() {
        _barcodeController.text = code;
        _barcodeFormat = BarcodeUtils.isValidEan13(code) ? 'EAN-13' : 'SCANNED';
      });
    }
  }

  Future<void> _showCreateCategoryDialog() async {
    final createdName = await showSingleInputDialog(
      context,
      title: 'New Category',
      labelText: 'Category Name',
      confirmLabel: 'Create',
      validator: (v) => Validators.requiredField(v, fieldName: 'Category Name'),
    );

    if (createdName != null && createdName.trim().isNotEmpty && mounted) {
      context.read<ProductBloc>().add(
        AddCategoryEvent(name: createdName.trim()),
      );
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final purchaseMinor =
        MoneyUtils.tryParseToMinorUnits(_purchasePriceController.text) ?? 0;
    final sellingMinor =
        MoneyUtils.tryParseToMinorUnits(_sellingPriceController.text) ?? 0;
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final minStock = int.tryParse(_minStockController.text.trim()) ?? 5;
    final now = DateTime.now().toIso8601String();
    final barcodeValue = _barcodeController.text.trim();

    final model = ProductModel(
      id: _originalProduct?.id,
      name: _nameController.text.trim(),
      sku: _skuController.text.trim().isEmpty
          ? null
          : _skuController.text.trim(),
      barcode: barcodeValue.isEmpty ? null : barcodeValue,
      barcodeFormat: barcodeValue.isEmpty
          ? null
          : (_barcodeFormat ??
                (BarcodeUtils.isValidEan13(barcodeValue)
                    ? 'EAN-13'
                    : 'CUSTOM')),
      categoryId: _selectedCategoryId,
      brand: _brandController.text.trim().isEmpty
          ? null
          : _brandController.text.trim(),
      purchasePriceMinor: purchaseMinor,
      sellingPriceMinor: sellingMinor,
      stockQuantity: stock,
      minStockLevel: minStock,
      unit: _selectedUnit,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      createdAt: _originalProduct?.createdAt ?? now,
      updatedAt: now,
    );

    if (widget.isEditing) {
      context.read<ProductBloc>().add(UpdateProductEvent(model));
    } else {
      context.read<ProductBloc>().add(AddProductEvent(model));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit product' : 'New product'),
      ),
      body: BlocConsumer<ProductBloc, ProductState>(
        listener: (context, state) {
          if (state.lastCreatedCategory != null) {
            setState(() {
              _selectedCategoryId = state.lastCreatedCategory!.id;
            });
          }
          if (state.lastSavedProduct != null) {
            context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
            if (mounted) {
              context.pop(state.lastSavedProduct);
            }
          } else if (state.actionError != null) {
            context.showErrorSnackBar(state.actionError!);
            context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
          }
        },
        builder: (context, state) {
          _hydrateForEdit(state);
          final isSubmitting = state.status == ProductStatus.submitting;

          return Form(
            key: _formKey,
            child: ListView(
              padding: pagePadding(context),
              children: [
                PageBody(
                  maxWidth: AppSpace.formMaxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FormSectionTitle('Details'),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Product Name *',
                          hintText: 'e.g. Coca-Cola 500ml',
                        ),
                        validator: (v) => Validators.requiredField(
                          v,
                          fieldName: 'Product Name',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _barcodeController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Barcode (optional)',
                                hintText: 'Scan or enter existing barcode',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: _scanBarcode,
                              icon: const Icon(Icons.qr_code_scanner),
                              label: const Text('Scan'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _skuController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'SKU (optional)',
                                hintText: 'e.g. ATL-000123',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () {
                                _skuController.text =
                                    BarcodeUtils.generateSku();
                              },
                              child: const Text('Auto SKU'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue:
                                  state.categories.any(
                                    (c) => c.id == _selectedCategoryId,
                                  )
                                  ? _selectedCategoryId
                                  : null,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Category',
                              ),
                              items: [
                                for (final cat in state.categories)
                                  DropdownMenuItem(
                                    value: cat.id,
                                    child: Text(cat.name),
                                  ),
                              ],
                              onChanged: (value) {
                                setState(() => _selectedCategoryId = value);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: _showCreateCategoryDialog,
                              icon: const Icon(Icons.add),
                              label: const Text('New'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _brandController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Brand (optional)',
                                hintText: 'e.g. Coca-Cola, CG Foods',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 1,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedUnit,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Unit',
                              ),
                              items: [
                                for (final unit in _units)
                                  DropdownMenuItem(
                                    value: unit,
                                    child: Text(
                                      unit,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedUnit = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xl),
                      const _FormSectionTitle('Pricing'),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _purchasePriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Purchase Price *',
                              ),
                              validator: (v) => Validators.nonNegativePrice(
                                v,
                                fieldName: 'Purchase Price',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _sellingPriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Selling Price *',
                              ),
                              validator: (v) => Validators.nonNegativePrice(
                                v,
                                fieldName: 'Selling Price',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xl),
                      const _FormSectionTitle('Stock'),
                      Row(
                        children: [
                          Expanded(
                            // When editing, stock is read-only: saving the form must
                            // not overwrite sales made while it was open. Stock is
                            // changed from the Inventory screen instead.
                            child: TextFormField(
                              controller: _stockController,
                              readOnly: widget.isEditing,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: widget.isEditing
                                    ? 'Stock Quantity'
                                    : 'Opening Stock *',
                                helperText: widget.isEditing
                                    ? 'Change stock from Inventory'
                                    : null,
                              ),
                              validator: widget.isEditing
                                  ? null
                                  : (v) => Validators.nonNegativeInt(
                                      v,
                                      fieldName: 'Opening Stock',
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _minStockController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Min Stock Level *',
                              ),
                              validator: (v) => Validators.nonNegativeInt(
                                v,
                                fieldName: 'Min Stock Level',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xl),
                      const _FormSectionTitle('Notes'),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Product Description (optional)',
                        ),
                      ),
                      const SizedBox(height: AppSpace.xl),
                      Divider(color: context.palette.border),
                      const SizedBox(height: AppSpace.lg),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.sm,
                        children: [
                          OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => context.pop(),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: isSubmitting ? null : _submit,
                            child: Text(
                              isSubmitting
                                  ? 'Saving...'
                                  : (widget.isEditing
                                        ? 'Save changes'
                                        : 'Save product'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
