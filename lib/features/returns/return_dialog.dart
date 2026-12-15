import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:flutter/material.dart';

/// Lets the cashier pick what comes back from [sale] and whether the
/// customer gets money back or credit towards an exchange. Returns the
/// saved return, or null when cancelled.
Future<SaleReturnModel?> showReturnDialog(
  BuildContext context, {
  required SaleModel sale,
  required String currencySymbol,
}) {
  return showDialog<SaleReturnModel>(
    context: context,
    builder: (_) =>
        _ReturnDialog(sale: sale, currencySymbol: currencySymbol),
  );
}

class _ReturnDialog extends StatefulWidget {
  const _ReturnDialog({required this.sale, required this.currencySymbol});

  final SaleModel sale;
  final String currencySymbol;

  @override
  State<_ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<_ReturnDialog> {
  final _service = sl<ReturnsService>();
  final _reason = TextEditingController();
  Map<int, int> _already = const {};
  final Map<int, int> _qty = {};
  ReturnKind _kind = ReturnKind.refund;
  late PaymentMethod _method = widget.sale.paymentMethod == PaymentMethod.credit
      ? (widget.sale.customerId != null
          ? PaymentMethod.credit
          : PaymentMethod.cash)
      : widget.sale.paymentMethod;
  bool _restock = true;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.sale.id;
    final already = id == null ? <int, int>{} : await _service.returnedQuantities(id);
    if (!mounted) return;
    setState(() {
      _already = already;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  int _left(SaleItemModel i) => i.quantity - (_already[i.id] ?? 0);

  List<ReturnLine> get _lines => [
        for (final i in widget.sale.items)
          if ((_qty[i.id] ?? 0) > 0) (item: i, quantity: _qty[i.id]!),
      ];

  String _money(int v) =>
      MoneyUtils.format(v, currencySymbol: widget.currencySymbol);

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await _service.createReturn(
        sale: widget.sale,
        lines: _lines,
        kind: _kind,
        refundMethod: _method,
        restock: _restock,
        reason: _reason.text,
      );
      if (mounted) Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      context.showErrorSnackBar(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final lines = _lines;
    final value = ReturnsService.valueOf(widget.sale, lines, _kind);
    final nothingLeft =
        !_loading && widget.sale.items.every((i) => _left(i) <= 0);

    return AlertDialog(
      title: Text('Return items · ${widget.sale.invoiceNumber}'),
      content: SizedBox(
        width: 520,
        child: _loading
            ? const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            : nothingLeft
                ? const Text('Everything on this bill has already been returned.')
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'How many of each item is coming back?',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final item in widget.sale.items)
                          _itemRow(context, item),
                        const Divider(height: 24),
                        SegmentedButton<ReturnKind>(
                          segments: const [
                            ButtonSegment(
                              value: ReturnKind.refund,
                              label: Text('Refund money'),
                              icon: Icon(Icons.payments_outlined),
                            ),
                            ButtonSegment(
                              value: ReturnKind.exchange,
                              label: Text('Exchange'),
                              icon: Icon(Icons.swap_horiz_rounded),
                            ),
                          ],
                          selected: {_kind},
                          onSelectionChanged: (s) =>
                              setState(() => _kind = s.first),
                        ),
                        const SizedBox(height: 12),
                        if (_kind == ReturnKind.refund)
                          DropdownButtonFormField<PaymentMethod>(
                            initialValue: _method,
                            decoration:
                                const InputDecoration(labelText: 'Refund paid by'),
                            items: [
                              for (final m in PaymentMethod.values)
                                if (m != PaymentMethod.credit ||
                                    widget.sale.customerId != null)
                                  DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      m == PaymentMethod.credit
                                          ? 'Take off what they owe (udharo)'
                                          : m.label,
                                    ),
                                  ),
                            ],
                            onChanged: (m) =>
                                setState(() => _method = m ?? _method),
                          )
                        else
                          Text(
                            'After saving, Point of Sale opens with this credit '
                            'taken off the new bill. Add the items the customer '
                            'takes instead. If the new items cost less, give '
                            'the difference back in cash.',
                            style: theme.textTheme.bodySmall,
                          ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _reason,
                          decoration: const InputDecoration(
                            labelText: 'Reason (optional)',
                            hintText: 'e.g. damaged, wrong size, expired',
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _restock,
                          onChanged: (v) => setState(() => _restock = v ?? true),
                          title: const Text('Put items back in stock'),
                          subtitle: const Text(
                            'Turn off for damaged or expired items.',
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.subtle,
                            border: Border(
                              left: BorderSide(color: p.brand, width: 3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _kind == ReturnKind.refund
                                      ? 'Give back to customer'
                                      : 'Credit for the new bill',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              Text(
                                _money(value),
                                style: AppTypography.tabular(
                                  theme.textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (!nothingLeft)
          FilledButton(
            onPressed: _saving || lines.isEmpty ? null : _save,
            child: Text(
              _kind == ReturnKind.refund ? 'Save refund' : 'Save and exchange',
            ),
          ),
      ],
    );
  }

  Widget _itemRow(BuildContext context, SaleItemModel item) {
    final left = _left(item);
    final q = _qty[item.id] ?? 0;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, style: theme.textTheme.bodyLarge),
                Text(
                  left <= 0
                      ? 'All ${item.quantity} returned already'
                      : 'Bought ${item.quantity} × ${_money(item.unitPriceMinor)}'
                          '${left < item.quantity ? ' · $left left' : ''}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'One less',
            onPressed: q > 0 ? () => setState(() => _qty[item.id!] = q - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$q',
              textAlign: TextAlign.center,
              style: AppTypography.tabular(theme.textTheme.titleMedium),
            ),
          ),
          IconButton(
            tooltip: 'One more',
            onPressed: item.id != null && q < left
                ? () => setState(() => _qty[item.id!] = q + 1)
                : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
