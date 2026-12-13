import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/single_input_dialog.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_state.dart';
import 'package:flutter/material.dart';

/// Displays POS totals (subtotal, discount, tax, grand total) and checkout actions.
class PosTotalsPanel extends StatelessWidget {
  const PosTotalsPanel({
    super.key,
    required this.state,
    required this.currencySymbol,
    required this.onDiscountChanged,
    required this.onTaxRateChanged,
    required this.onClearCart,
    required this.onCheckout,
  });

  final PosState state;
  final String currencySymbol;
  final ValueChanged<int> onDiscountChanged;
  final ValueChanged<int> onTaxRateChanged;
  final VoidCallback onClearCart;
  final VoidCallback onCheckout;

  Future<void> _editDiscount(BuildContext context) async {
    final raw = await showSingleInputDialog(
      context,
      title: 'Bill Discount',
      labelText: 'Discount Amount ($currencySymbol)',
      initialValue: MoneyUtils.toMajorUnits(state.discountMinor).toString(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
    if (raw != null) {
      final minor = MoneyUtils.tryParseToMinorUnits(raw) ?? 0;
      onDiscountChanged(minor < 0 ? 0 : minor);
    }
  }

  Future<void> _editTax(BuildContext context) async {
    final raw = await showSingleInputDialog(
      context,
      title: 'Tax Rate (%)',
      labelText: 'Tax Percentage (e.g. 13 for 13%)',
      initialValue: (state.taxRateBps / 100).toStringAsFixed(2),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
    if (raw != null) {
      final pct = double.tryParse(raw.trim()) ?? 0;
      final bps = (pct * 100).round().clamp(0, 10000);
      onTaxRateChanged(bps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCheckingOut = state.status == PosStatus.checkingOut;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SummaryLine(
              label: 'Subtotal (${state.totalItems} items)',
              value: MoneyUtils.format(
                state.subtotalMinor,
                currencySymbol: currencySymbol,
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => _editDiscount(context),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: _SummaryLine(
                  label: 'Discount (tap to edit)',
                  value:
                      '- ${MoneyUtils.format(state.effectiveDiscountMinor, currencySymbol: currencySymbol)}',
                  labelColor: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => _editTax(context),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: _SummaryLine(
                  label:
                      'Tax (${(state.taxRateBps / 100).toStringAsFixed(2)}% - tap)',
                  value: MoneyUtils.format(
                    state.taxMinor,
                    currencySymbol: currencySymbol,
                  ),
                  labelColor: theme.colorScheme.primary,
                ),
              ),
            ),
            const Divider(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Grand Total',
                    style: theme.textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  MoneyUtils.format(
                    state.grandTotalMinor,
                    currencySymbol: currencySymbol,
                  ),
                  style: AppTypography.tabular(
                    theme.textTheme.headlineMedium?.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed:
                      state.isCartEmpty || isCheckingOut ? null : onClearCart,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      foregroundColor: theme.colorScheme.onSecondary,
                    ),
                    onPressed:
                        state.isCartEmpty || isCheckingOut ? null : onCheckout,
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(
                      isCheckingOut ? 'Processing...' : 'Checkout & Pay',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.labelColor,
  });

  final String label;
  final String value;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(color: labelColor),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTypography.tabular(theme.textTheme.labelLarge),
        ),
      ],
    );
  }
}
