import 'package:atlasims/core/utils/validators.dart';
import 'package:atlasims/features/inventory/model/stock_movement_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:flutter/material.dart';

class StockAdjustmentInput {
  const StockAdjustmentInput({
    required this.type,
    required this.quantity,
    required this.reason,
  });

  final StockAdjustmentType type;
  final int quantity;
  final String reason;
}

/// Modal dialog to perform audited stock increase, decrease, or stocktake.
Future<StockAdjustmentInput?> showStockAdjustmentDialog(
  BuildContext context, {
  required ProductModel product,
  StockAdjustmentType initialType = StockAdjustmentType.restock,
}) {
  return showDialog<StockAdjustmentInput>(
    context: context,
    builder: (_) => _StockAdjustmentDialog(
      product: product,
      initialType: initialType,
    ),
  );
}

class _StockAdjustmentDialog extends StatefulWidget {
  const _StockAdjustmentDialog({
    required this.product,
    required this.initialType,
  });

  final ProductModel product;
  final StockAdjustmentType initialType;

  @override
  State<_StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<_StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  late StockAdjustmentType _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _quantityController.text =
        _selectedType == StockAdjustmentType.setExact
            ? '${widget.product.stockQuantity}'
            : '1';
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qtyLabel = _selectedType == StockAdjustmentType.setExact
        ? 'New Exact Stock (${widget.product.unit})'
        : 'Quantity (${widget.product.unit})';

    return AlertDialog(
      title: Text('Adjust Stock: ${widget.product.name}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Current Stock: ${widget.product.stockQuantity} ${widget.product.unit}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<StockAdjustmentType>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(labelText: 'Adjustment Type'),
                  items: [
                    for (final type in StockAdjustmentType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedType = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: qtyLabel),
                  validator: (value) {
                    if (_selectedType == StockAdjustmentType.setExact) {
                      return Validators.nonNegativeInt(
                        value,
                        fieldName: 'New Stock',
                      );
                    }
                    final baseErr = Validators.positiveInt(
                      value,
                      fieldName: 'Quantity',
                    );
                    if (baseErr != null) return baseErr;
                    if (_selectedType == StockAdjustmentType.decrease ||
                        _selectedType == StockAdjustmentType.damage) {
                      final parsed = int.parse(value!.trim());
                      if (parsed > widget.product.stockQuantity) {
                        return 'Cannot exceed current stock (${widget.product.stockQuantity})';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason *',
                    hintText: 'e.g. Supplier restock, Damaged pack, Physical count',
                  ),
                  validator: (value) =>
                      Validators.requiredField(value, fieldName: 'Reason'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(
                StockAdjustmentInput(
                  type: _selectedType,
                  quantity: int.parse(_quantityController.text.trim()),
                  reason: _reasonController.text.trim(),
                ),
              );
            }
          },
          child: const Text('Save Adjustment'),
        ),
      ],
    );
  }
}
