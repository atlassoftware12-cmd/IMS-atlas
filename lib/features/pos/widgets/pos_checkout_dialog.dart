import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/features/customers/customer_picker_field.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:flutter/material.dart';

class CheckoutDialogResult {
  const CheckoutDialogResult({
    required this.paidMinor,
    required this.paymentMethod,
    this.customerName,
    this.customerId,
    this.notes,
  });

  final int paidMinor;
  final PaymentMethod paymentMethod;
  final String? customerName;
  final int? customerId;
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
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  PartyModel? _customer;
  bool _saving = false;

  bool get _credit => _paymentMethod == PaymentMethod.credit;
  bool get _newCustomer =>
      _customer == null && _customerController.text.trim().isNotEmpty;

  Future<void> _complete() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    var customer = _customer;
    final typed = _customerController.text.trim();
    if (customer == null && _credit && typed.isNotEmpty) {
      setState(() => _saving = true);
      try {
        customer = await sl<CustomersService>().save(
          PartyModel(name: typed, phone: _phoneController.text),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        context.showErrorSnackBar('Could not add customer: $e');
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(
      CheckoutDialogResult(
        paidMinor: _paidMinor,
        paymentMethod: _paymentMethod,
        customerName: customer?.name ?? (typed.isEmpty ? null : typed),
        customerId: customer?.id,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );
  }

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
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Exact amount plus the next round note values above it (100/500/1000).
  List<int> _quickCashOptions() {
    final total = widget.grandTotalMinor;
    final options = <int>{total};
    for (final step in const [10000, 50000, 100000]) {
      final rounded = ((total + step - 1) ~/ step) * step;
      if (rounded > total) options.add(rounded);
    }
    return options.toList()..sort();
  }

  int get _paidMinor =>
      MoneyUtils.tryParseToMinorUnits(_paidController.text) ?? 0;

  int get _changeMinor => _paidMinor > widget.grandTotalMinor
      ? _paidMinor - widget.grandTotalMinor
      : 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Take payment'),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.lg,
                    vertical: AppSpace.md,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.subtle,
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total due', style: theme.textTheme.bodyMedium),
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
                SegmentedButton<PaymentMethod>(
                  showSelectedIcon: false,
                  segments: [
                    for (final method in PaymentMethod.values)
                      ButtonSegment(
                        value: method,
                        label: Text(
                          method == PaymentMethod.qr ? 'QR' : method.label,
                        ),
                      ),
                  ],
                  selected: {_paymentMethod},
                  onSelectionChanged: (value) {
                    final wasCredit = _credit;
                    setState(() => _paymentMethod = value.first);
                    // Udharo: nothing paid now by default. Back from
                    // credit: assume the full amount again.
                    if (_credit != wasCredit) {
                      _paidController.text = MoneyUtils.toMajorUnits(
                        _credit ? 0 : widget.grandTotalMinor,
                      ).toString();
                    }
                    _formKey.currentState?.validate();
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _paidController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: _credit
                        ? 'Paid now (${widget.currencySymbol})'
                        : 'Amount received (${widget.currencySymbol})',
                    helperText: _credit
                        ? 'The rest goes on the customer\'s account '
                            '(${MoneyUtils.format((widget.grandTotalMinor - _paidMinor).clamp(0, widget.grandTotalMinor), currencySymbol: widget.currencySymbol)})'
                        : null,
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
                if (_paymentMethod == PaymentMethod.cash) ...[
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: [
                      for (final amount in _quickCashOptions())
                        ActionChip(
                          label: Text(
                            amount == widget.grandTotalMinor
                                ? 'Exact'
                                : MoneyUtils.format(
                                    amount,
                                    currencySymbol: widget.currencySymbol,
                                  ),
                            style: AppTypography.tabular(null),
                          ),
                          onPressed: () => setState(() {
                            _paidController.text = MoneyUtils.toMajorUnits(
                              amount,
                            ).toStringAsFixed(amount % 100 == 0 ? 0 : 2);
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Change', style: theme.textTheme.bodyMedium),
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
                CustomerPickerField(
                  controller: _customerController,
                  required: _credit,
                  selected: _customer,
                  onSelected: (c) => setState(() => _customer = c),
                ),
                if (_credit && _newCustomer) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone (new customer, optional)',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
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
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.secondary,
            foregroundColor: theme.colorScheme.onSecondary,
          ),
          onPressed: _saving ? null : _complete,
          child: const Text('Complete sale'),
        ),
      ],
    );
  }
}
