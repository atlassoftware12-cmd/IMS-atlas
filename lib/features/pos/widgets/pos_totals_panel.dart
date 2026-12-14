import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/single_input_dialog.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_state.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Bill summary and the Charge action. Discount and tax are inline,
/// tappable rows; the total is the largest thing on the screen.
class PosTotalsPanel extends StatelessWidget {
  const PosTotalsPanel({
    super.key,
    required this.state,
    required this.currencySymbol,
    required this.onDiscountChanged,
    required this.onTaxRateChanged,
    required this.onCheckout,
  });

  final PosState state;
  final String currencySymbol;
  final ValueChanged<int> onDiscountChanged;
  final ValueChanged<int> onTaxRateChanged;
  final VoidCallback onCheckout;

  Future<void> _editDiscount(BuildContext context) async {
    final raw = await showSingleInputDialog(
      context,
      title: 'Discount',
      labelText: 'Amount off the bill ($currencySymbol)',
      initialValue: state.discountMinor == 0
          ? ''
          : MoneyUtils.toMajorUnits(state.discountMinor).toString(),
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
      title: 'Tax rate',
      labelText: 'Percent, e.g. 13 for VAT',
      initialValue: _pct(state.taxRateBps),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
    if (raw != null) {
      final pct = double.tryParse(raw.trim()) ?? 0;
      final bps = (pct * 100).round().clamp(0, 10000);
      onTaxRateChanged(bps);
    }
  }

  static String _pct(int bps) {
    final v = bps / 100;
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final isCheckingOut = state.status == PosStatus.checkingOut;
    String money(int v) => MoneyUtils.format(v, currencySymbol: currencySymbol);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryLine(label: 'Subtotal', value: money(state.subtotalMinor)),
          _SummaryLine(
            label: 'Discount',
            value: state.effectiveDiscountMinor == 0
                ? 'Add'
                : '− ${money(state.effectiveDiscountMinor)}',
            valueIsAction: state.effectiveDiscountMinor == 0,
            onTap: () => _editDiscount(context),
          ),
          _SummaryLine(
            label: 'Tax ${_pct(state.taxRateBps)}%',
            value: money(state.taxMinor),
            onTap: () => _editTax(context),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
            child: Divider(color: palette.border),
          ),
          Row(
            children: [
              Text('Total', style: theme.textTheme.titleMedium),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: AnimatedCount(
                    value: state.grandTotalMinor,
                    duration: const Duration(milliseconds: 450),
                    format: (v) => money(v.round()),
                    style: AppTypography.tabular(
                      theme.textTheme.displaySmall?.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          AnimatedContainer(
            duration: Motion.of(context, Motion.base),
            curve: Motion.curve,
            height: 56,
            decoration: BoxDecoration(
              gradient: state.isCartEmpty ? null : AppColors.moneyGradient,
              color: state.isCartEmpty ? palette.subtle : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: state.isCartEmpty
                  ? const []
                  : [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: state.isCartEmpty || isCheckingOut ? null : onCheckout,
              child: isCheckingOut
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onSecondary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!state.isCartEmpty) ...[
                          const Icon(Icons.bolt_rounded, size: 20),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          state.isCartEmpty
                              ? 'Charge'
                              : 'Charge ${money(state.grandTotalMinor)}',
                          style: AppTypography.tabular(null),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.onTap,
    this.valueIsAction = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool valueIsAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: palette.textTertiary,
                  ),
                ],
              ],
            ),
          ),
          Text(
            value,
            style: AppTypography.tabular(
              valueIsAction
                  ? theme.textTheme.labelLarge?.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: palette.borderStrong,
                    )
                  : theme.textTheme.bodyMedium?.copyWith(
                      color: palette.textPrimary,
                    ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpace.radiusSm),
      child: row,
    );
  }
}
