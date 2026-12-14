import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:flutter/material.dart';

/// Shown after a sale is saved. The cashier's next job is handing back
/// change, so change due is the largest figure; receipt actions are
/// secondary and "New sale" is the default next step.
class PosInvoiceSuccessDialog extends StatelessWidget {
  const PosInvoiceSuccessDialog({
    super.key,
    required this.sale,
    required this.currencySymbol,
    required this.onPrintInvoice,
    required this.onSavePdf,
    required this.onNewBill,
  });

  final SaleModel sale;
  final String currencySymbol;
  final VoidCallback onPrintInvoice;
  final VoidCallback onSavePdf;
  final VoidCallback onNewBill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    String money(int v) => MoneyUtils.format(v, currencySymbol: currencySymbol);
    final hasChange = sale.changeMinor > 0;
    final isCredit = sale.paymentMethod == PaymentMethod.credit;
    final due = sale.grandTotalMinor - sale.paidMinor;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Motion.of(
                    context,
                    const Duration(milliseconds: 700),
                  ),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: AppColors.moneyGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.4),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 36,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Text(
                'Sale complete',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpace.xl),
              Text(
                isCredit && due > 0
                    ? 'Due on credit'
                    : (hasChange ? 'Change to give' : 'Total paid'),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: AppSpace.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  isCredit && due > 0
                      ? money(due)
                      : (hasChange
                            ? money(sale.changeMinor)
                            : money(sale.grandTotalMinor)),
                  style: AppTypography.tabular(
                    theme.textTheme.displaySmall?.copyWith(
                      color: hasChange || (isCredit && due > 0)
                          ? palette.positive
                          : palette.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Divider(color: palette.border),
              const SizedBox(height: AppSpace.sm),
              _row(context, 'Total', money(sale.grandTotalMinor)),
              _row(
                context,
                'Paid · ${sale.paymentMethod.label}',
                money(sale.paidMinor),
              ),
              _row(context, 'Items', '${sale.totalItems}'),
              _row(context, 'Invoice', sale.invoiceNumber),
              const SizedBox(height: AppSpace.xl),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: onPrintInvoice,
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print'),
                  ),
                  TextButton.icon(
                    onPressed: onSavePdf,
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('PDF'),
                  ),
                  const Spacer(),
                  FilledButton(
                    autofocus: true,
                    onPressed: onNewBill,
                    child: const Text('New sale'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
          Text(
            value,
            style: AppTypography.tabular(
              theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
