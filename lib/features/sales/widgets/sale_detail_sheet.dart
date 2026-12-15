import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/invoice_pdf_service.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_bloc.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_event.dart';
import 'package:atlasims/features/returns/return_dialog.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Displays an itemized historical invoice with PDF export and printing.
Future<void> showSaleDetailSheet(BuildContext context, SaleModel sale) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SaleDetailSheet(sale: sale),
  );
}

class _SaleDetailSheet extends StatefulWidget {
  const _SaleDetailSheet({required this.sale});

  final SaleModel sale;

  @override
  State<_SaleDetailSheet> createState() => _SaleDetailSheetState();
}

class _SaleDetailSheetState extends State<_SaleDetailSheet> {
  SaleModel get sale => widget.sale;
  List<SaleReturnModel> _returns = const [];

  @override
  void initState() {
    super.initState();
    _loadReturns();
  }

  Future<void> _loadReturns() async {
    final id = sale.id;
    if (id == null) return;
    final list = await sl<ReturnsService>().returnsForSale(id);
    if (mounted) setState(() => _returns = list);
  }

  Future<void> _startReturn(String currencySymbol) async {
    final saved = await showReturnDialog(
      context,
      sale: sale,
      currencySymbol: currencySymbol,
    );
    if (saved == null || !mounted) return;
    final amount = MoneyUtils.format(
      saved.amountMinor,
      currencySymbol: currencySymbol,
    );
    if (saved.kind == ReturnKind.exchange) {
      final pos = context.read<PosBloc>();
      final router = GoRouter.of(context);
      context.showSuccessSnackBar(
        'Exchange ${saved.returnNumber}: $amount credit is taken off the '
        'next bill. Add the new items.',
      );
      Navigator.of(context).pop();
      pos.add(PosUpdateDiscountEvent(saved.amountMinor));
      router.go(AppRoutes.pos);
    } else {
      context.showSuccessSnackBar(
        'Refund ${saved.returnNumber} saved. Give $amount back '
        'by ${saved.refundMethod?.label ?? 'cash'}.',
      );
      _loadReturns();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsBloc>().state.settings;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final pdfService = sl<InvoicePdfService>();
    final parsed = DateTime.tryParse(sale.createdAt);
    final dateText = parsed == null
        ? sale.createdAt
        : NepaliDate.both(parsed, withTime: true);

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
              for (final r in _returns)
                _line(
                  context,
                  '${r.kind.label} ${r.returnNumber} · '
                      '${r.totalQuantity} item${r.totalQuantity == 1 ? '' : 's'}'
                      '${r.reason == null ? '' : ' · ${r.reason}'}',
                  r.kind == ReturnKind.refund
                      ? '- ${MoneyUtils.format(r.amountMinor, currencySymbol: currencySymbol)}'
                      : 'credit ${MoneyUtils.format(r.amountMinor, currencySymbol: currencySymbol)}',
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: sale.id == null
                    ? null
                    : () => _startReturn(currencySymbol),
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Return or exchange items'),
              ),
              const SizedBox(height: 10),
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
