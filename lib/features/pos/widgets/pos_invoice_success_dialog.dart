import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:flutter/material.dart';

/// Confirmation dialog displayed after atomic checkout succeeds.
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
    return AlertDialog(
      icon: const Icon(
        Icons.check_circle_rounded,
        color: AppColors.success,
        size: 48,
      ),
      title: const Text('Payment Confirmed'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sale.invoiceNumber,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _row(
              context,
              'Items Sold',
              '${sale.totalItems}',
            ),
            _row(
              context,
              'Grand Total',
              MoneyUtils.format(
                sale.grandTotalMinor,
                currencySymbol: currencySymbol,
              ),
            ),
            _row(
              context,
              'Paid (${sale.paymentMethod.label})',
              MoneyUtils.format(
                sale.paidMinor,
                currencySymbol: currencySymbol,
              ),
            ),
            _row(
              context,
              'Change',
              MoneyUtils.format(
                sale.changeMinor,
                currencySymbol: currencySymbol,
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: onSavePdf,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Save PDF'),
        ),
        OutlinedButton.icon(
          onPressed: onPrintInvoice,
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print'),
        ),
        FilledButton(
          onPressed: onNewBill,
          child: const Text('New Bill'),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: AppTypography.tabular(
              Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}
