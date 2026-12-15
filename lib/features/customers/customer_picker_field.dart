import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:flutter/material.dart';

/// Type a name or phone to pick a saved customer. A name that matches no
/// one is kept as typed (and, for credit sales, saved as a new customer).
class CustomerPickerField extends StatefulWidget {
  const CustomerPickerField({
    super.key,
    required this.controller,
    required this.selected,
    required this.onSelected,
    this.required = false,
  });

  final TextEditingController controller;
  final PartyModel? selected;
  final ValueChanged<PartyModel?> onSelected;
  final bool required;

  @override
  State<CustomerPickerField> createState() => _CustomerPickerFieldState();
}

class _CustomerPickerFieldState extends State<CustomerPickerField> {
  final _focus = FocusNode();
  final _service = sl<CustomersService>();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    return RawAutocomplete<PartyModel>(
      textEditingController: widget.controller,
      focusNode: _focus,
      displayStringForOption: (c) => c.name,
      optionsBuilder: (value) async {
        final q = value.text.trim();
        if (q.isEmpty) return const [];
        return (await _service.list(query: q)).take(6);
      },
      onSelected: widget.onSelected,
      fieldViewBuilder: (context, controller, focus, onSubmit) => TextFormField(
        controller: controller,
        focusNode: focus,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: widget.required
              ? 'Customer (needed for credit)'
              : 'Customer (optional)',
          hintText: 'Type a name or phone',
          prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
          helperText: sel != null
              ? (sel.balanceMinor > 0
                    ? 'Already owes ${MoneyUtils.format(sel.balanceMinor)}'
                    : 'Saved customer')
              : (widget.required && controller.text.trim().isNotEmpty
                    ? 'New customer: will be added to Customers'
                    : null),
        ),
        onChanged: (text) {
          if (sel != null && text.trim() != sel.name) widget.onSelected(null);
          setState(() {});
        },
        validator: (v) => widget.required && (v == null || v.trim().isEmpty)
            ? 'Credit sales need a customer'
            : null,
      ),
      optionsViewBuilder: (context, onSelect, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final c in options)
                  ListTile(
                    dense: true,
                    title: Text(c.name),
                    subtitle: Text(
                      [
                        if (c.phone != null) c.phone!,
                        if (c.balanceMinor > 0)
                          'owes ${MoneyUtils.format(c.balanceMinor)}',
                      ].join(' · '),
                    ),
                    onTap: () => onSelect(c),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
