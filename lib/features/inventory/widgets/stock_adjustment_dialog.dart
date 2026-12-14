import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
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
    builder: (_) =>
        _StockAdjustmentDialog(product: product, initialType: initialType),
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
    _quantityController.text = _selectedType == StockAdjustmentType.setExact
        ? '${widget.product.stockQuantity}'
        : '1';
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  int? _previewStock() {
    final qty = int.tryParse(_quantityController.text.trim());
    if (qty == null) return null;
    final current = widget.product.stockQuantity;
    return switch (_selectedType) {
      StockAdjustmentType.restock ||
      StockAdjustmentType.customerReturn => current + qty,
      StockAdjustmentType.decrease ||
      StockAdjustmentType.damage => current - qty,
      StockAdjustmentType.setExact => qty,
    };
  }

  @override
  Widget build(BuildContext context) {
    final qtyLabel = _selectedType == StockAdjustmentType.setExact
        ? 'New Exact Stock (${widget.product.unit})'
        : 'Quantity (${widget.product.unit})';

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Adjust stock'),
          const SizedBox(height: AppSpace.xs),
          Text(
            widget.product.name,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final type in StockAdjustmentType.values)
                      ChoiceChip(
                        label: Text(type.label),
                        selected: _selectedType == type,
                        onSelected: (_) => setState(() => _selectedType = type),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: qtyLabel),
                  onChanged: (_) => setState(() {}),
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
                    hintText:
                        'e.g. Supplier restock, Damaged pack, Physical count',
                  ),
                  validator: (value) =>
                      Validators.requiredField(value, fieldName: 'Reason'),
                ),
                const SizedBox(height: AppSpace.lg),
                _StockPreview(
                  current: widget.product.stockQuantity,
                  next: _previewStock(),
                  unit: widget.product.unit,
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
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _StockPreview extends StatelessWidget {
  const _StockPreview({
    required this.current,
    required this.next,
    required this.unit,
  });

  final int current;
  final int? next;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final style = AppTypography.tabular(theme.textTheme.titleSmall);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: palette.subtle,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Row(
        children: [
          Expanded(child: Text('On hand', style: theme.textTheme.bodySmall)),
          Text('$current', style: style),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 14,
              color: palette.textTertiary,
            ),
          ),
          Text(
            next == null ? '–' : '$next $unit',
            style: style.copyWith(
              color: next != null && next! < 0 ? palette.danger : null,
            ),
          ),
        ],
      ),
    );
  }
}
