import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/invoice_pdf_service.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Displays an itemized historical invoice with PDF export and printing.
Future<void> showSaleDetailSheet(BuildContext context, SaleModel sale) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SaleDetailSheet(sale: sale),
  );
}

class _SaleDetailSheet extends StatelessWidget {
  const _SaleDetailSheet({required this.sale});

  final SaleModel sale;

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsBloc>().state.settings;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final pdfService = sl<InvoicePdfService>();
    final dateText =
        DateTime.tryParse(sale.createdAt)?.formattedDateTime ?? sale.createdAt;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.95,
      builder: (sheetContext, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.invoiceNumber,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '$dateText • ${sale.paymentMethod.label}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              if (sale.customerName != null) ...[
                const SizedBox(height: 6),
                Text('Customer: ${sale.customerName}'),
              ],
              const Divider(height: 20),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: sale.items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final item = sale.items[index];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.productName),
                      subtitle: Text(
                        '${item.quantity} x ${MoneyUtils.format(item.unitPriceMinor, currencySymbol: currencySymbol)}',
                      ),
                      trailing: Text(
                        MoneyUtils.format(
                          item.lineTotalMinor,
                          currencySymbol: currencySymbol,
                        ),
                        style: AppTypography.tabular(
                          Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 16),
              _line(
                context,
                'Subtotal (${sale.totalItems} items)',
                MoneyUtils.format(
                  sale.subtotalMinor,
                  currencySymbol: currencySymbol,
                ),
              ),
              if (sale.discountMinor > 0)
                _line(
                  context,
                  'Discount',
                  '- ${MoneyUtils.format(sale.discountMinor, currencySymbol: currencySymbol)}',
                ),
              if (sale.taxMinor > 0)
                _line(
                  context,
                  'Tax (${(sale.taxRateBps / 100).toStringAsFixed(2)}%)',
                  MoneyUtils.format(
                    sale.taxMinor,
                    currencySymbol: currencySymbol,
                  ),
                ),
              _line(
                context,
                'Grand Total',
                MoneyUtils.format(
                  sale.grandTotalMinor,
                  currencySymbol: currencySymbol,
                ),
                bold: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final path = await pdfService.saveInvoicePdf(
                            sale: sale,
                            storeName: storeName,
                            storeAddress: settings?.storeAddress,
                            storePhone: settings?.storePhone,
                            currencySymbol: currencySymbol,
                          );
                          if (context.mounted) {
                            context.showSuccessSnackBar('Saved PDF to $path');
                          }
                        } catch (error) {
                          if (context.mounted) {
                            context.showErrorSnackBar('Save failed: $error');
                          }
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Save PDF'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        try {
                          await pdfService.printInvoice(
                            sale: sale,
                            storeName: storeName,
                            storeAddress: settings?.storeAddress,
                            storePhone: settings?.storePhone,
                            currencySymbol: currencySymbol,
                          );
                        } catch (error) {
                          if (context.mounted) {
                            context.showErrorSnackBar('Print failed: $error');
                          }
                        }
                      },
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Print Invoice'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _line(
    BuildContext context,
    String label,
    String value, {
    bool bold = false,
  }) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: AppTypography.tabular(style)),
        ],
      ),
    );
  }
}
