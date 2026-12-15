import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:flutter/material.dart';

/// Add or edit a customer or supplier. Returns the edited copy, not saved.
Future<PartyModel?> showPartyForm(
  BuildContext context, {
  required String kind,
  PartyModel? initial,
}) {
  final name = TextEditingController(text: initial?.name);
  final phone = TextEditingController(text: initial?.phone);
  final address = TextEditingController(text: initial?.address);
  final notes = TextEditingController(text: initial?.notes);
  final formKey = GlobalKey<FormState>();
  return showDialog<PartyModel>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(initial == null ? 'Add $kind' : 'Edit $kind'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  autofocus: initial == null,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: address,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: notes,
                  decoration: const InputDecoration(labelText: 'Note'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(
              ctx,
              PartyModel(
                id: initial?.id,
                name: name.text,
                phone: phone.text,
                address: address.text,
                notes: notes.text,
              ),
            );
          },
          child: Text(initial == null ? 'Add $kind' : 'Save'),
        ),
      ],
    ),
  );
}

typedef PaymentInput = ({int amountMinor, PaymentMethod method, String? note});

/// Asks how much was paid, how, and an optional note.
Future<PaymentInput?> showPaymentForm(
  BuildContext context, {
  required String title,
  required String currencySymbol,
  int? suggestedMinor,
}) {
  final amount = TextEditingController(
    text: suggestedMinor == null || suggestedMinor <= 0
        ? ''
        : MoneyUtils.toMajorUnits(
            suggestedMinor,
          ).toStringAsFixed(suggestedMinor % 100 == 0 ? 0 : 2),
  );
  final note = TextEditingController();
  var method = PaymentMethod.cash;
  final formKey = GlobalKey<FormState>();
  return showDialog<PaymentInput>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: amount,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount ($currencySymbol)',
                  ),
                  validator: (v) {
                    final m = MoneyUtils.tryParseToMinorUnits(v ?? '');
                    return m == null || m <= 0 ? 'Enter an amount' : null;
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<PaymentMethod>(
                  showSelectedIcon: false,
                  segments: [
                    for (final m in PaymentMethod.values)
                      if (m != PaymentMethod.credit)
                        ButtonSegment(
                          value: m,
                          label: Text(m == PaymentMethod.qr ? 'QR' : m.label),
                        ),
                  ],
                  selected: {method},
                  onSelectionChanged: (s) => setState(() => method = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, (
                amountMinor: MoneyUtils.tryParseToMinorUnits(amount.text)!,
                method: method,
                note: note.text.trim().isEmpty ? null : note.text.trim(),
              ));
            },
            child: const Text('Save payment'),
          ),
        ],
      ),
    ),
  );
}
