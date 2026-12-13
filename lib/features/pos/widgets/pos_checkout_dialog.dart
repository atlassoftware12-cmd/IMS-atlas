import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:flutter/material.dart';

class CheckoutDialogResult {
  const CheckoutDialogResult({
    required this.paidMinor,
    required this.paymentMethod,
    this.customerName,
    this.notes,
  });

  final int paidMinor;
  final PaymentMethod paymentMethod;
  final String? customerName;
  final String? notes;
}

/// Payment collection dialog for finalizing a POS sale.
Future<CheckoutDialogResult?> showPosCheckoutDialog(
  BuildContext context, {
  required int grandTotalMinor,
  required String currencySymbol,
}) {
  return showDialog<CheckoutDialogResult>(
    context: context,
    builder: (_) => _PosCheckoutDialog(
      grandTotalMinor: grandTotalMinor,
      currencySymbol: currencySymbol,
    ),
  );
}

class _PosCheckoutDialog extends StatefulWidget {
  const _PosCheckoutDialog({
    required this.grandTotalMinor,
    required this.currencySymbol,
  });

  final int grandTotalMinor;
  final String currencySymbol;

  @override
  State<_PosCheckoutDialog> createState() => _PosCheckoutDialogState();
}

class _PosCheckoutDialogState extends State<_PosCheckoutDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _paidController;
  final _customerController = TextEditingController();
  final _notesController = TextEditingController();
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  @override
  void initState() {
    super.initState();
    _paidController = TextEditingController(
      text: MoneyUtils.toMajorUnits(widget.grandTotalMinor).toString(),
    );
  }

  @override
  void dispose() {
    _paidController.dispose();
    _customerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int get _paidMinor => MoneyUtils.tryParseToMinorUnits(_paidController.text) ?? 0;

  int get _changeMinor => _paidMinor > widget.grandTotalMinor
      ? _paidMinor - widget.grandTotalMinor
      : 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Complete Payment'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Grand Total', style: theme.textTheme.titleMedium),
                      Text(
                        MoneyUtils.format(
                          widget.grandTotalMinor,
                          currencySymbol: widget.currencySymbol,
                        ),
                        style: AppTypography.tabular(
                          theme.textTheme.headlineMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<PaymentMethod>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: [
                    for (final method in PaymentMethod.values)
                      DropdownMenuItem(
                        value: method,
                        child: Text(method.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _paymentMethod = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _paidController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount Paid (${widget.currencySymbol})',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final parsed = MoneyUtils.tryParseToMinorUnits(value ?? '');
                    if (parsed == null || parsed < 0) {
                      return 'Enter a valid amount';
                    }
                    if (_paymentMethod != PaymentMethod.credit &&
                        parsed < widget.grandTotalMinor) {
                      return 'Amount must cover grand total';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Change Due', style: theme.textTheme.bodyMedium),
                    Text(
                      MoneyUtils.format(
                        _changeMinor,
                        currencySymbol: widget.currencySymbol,
                      ),
                      style: AppTypography.tabular(theme.textTheme.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _customerController,
                  decoration: const InputDecoration(
                    labelText: 'Customer Name (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Bill Notes (optional)',
                  ),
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
        FilledButton.icon(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(
                CheckoutDialogResult(
                  paidMinor: _paidMinor,
                  paymentMethod: _paymentMethod,
                  customerName: _customerController.text.trim().isEmpty
                      ? null
                      : _customerController.text.trim(),
                  notes: _notesController.text.trim().isEmpty
                      ? null
                      : _notesController.text.trim(),
                ),
              );
            }
          },
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Confirm Sale'),
        ),
      ],
    );
  }
}
