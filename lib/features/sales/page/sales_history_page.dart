import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/sales/bloc/sales_event.dart';
import 'package:atlasims/features/sales/bloc/sales_state.dart';
import 'package:atlasims/features/sales/widgets/sale_detail_sheet.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/reports/daily_report_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Displays completed POS sales invoices with search, payment filter, and receipt reprint.
class SalesHistoryPage extends StatefulWidget {
  const SalesHistoryPage({super.key});

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<SalesBloc>().add(const LoadSalesHistoryEvent());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.select<SettingsBloc, String>(
      (b) =>
          b.state.settings?.currencySymbol ??
          AppConstants.defaultCurrencySymbol,
    );
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Sales',
        subtitle: 'Every invoice, newest first',
        actions: [
          OutlinedButton.icon(
            onPressed: () => openDailyReport(context),
            icon: const Icon(Icons.summarize_outlined, size: 18),
            label: const Text('Day closing'),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                context.read<SalesBloc>().add(const LoadSalesHistoryEvent()),
          ),
        ],
      ),
      body: BlocBuilder<SalesBloc, SalesState>(
        builder: (context, state) {
          final theme = Theme.of(context);
          final search = TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search invoice number or customer',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        context.read<SalesBloc>().add(
                          const SearchSalesEvent(''),
                        );
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              setState(() {});
              context.read<SalesBloc>().add(SearchSalesEvent(value));
            },
          );
          final chips = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: state.paymentFilter == null,
                  onSelected: (_) => context.read<SalesBloc>().add(
                    const FilterSalesPaymentEvent(null),
                  ),
                ),
                for (final method in PaymentMethod.values) ...[
                  const SizedBox(width: AppSpace.sm),
                  ChoiceChip(
                    label: Text(method.label),
                    selected: state.paymentFilter == method,
                    onSelected: (_) => context.read<SalesBloc>().add(
                      FilterSalesPaymentEvent(
                        state.paymentFilter == method ? null : method,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );

          final total = state.sales.fold<int>(
            0,
            (sum, s) => sum + s.grandTotalMinor,
          );

          return Padding(
            padding: pagePadding(
              context,
              top: AppSpace.lg,
            ).copyWith(bottom: AppSpace.lg),
            child: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    Row(
                      children: [
                        SizedBox(width: 380, child: search),
                        const SizedBox(width: AppSpace.lg),
                        Expanded(child: chips),
                      ],
                    )
                  else ...[
                    search,
                    const SizedBox(height: AppSpace.md),
                    chips,
                  ],
                  if (state.sales.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.lg),
                    Text.rich(
                      TextSpan(
                        style: theme.textTheme.bodySmall,
                        children: [
                          TextSpan(
                            text: '${state.sales.length}',
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall,
                            ),
                          ),
                          TextSpan(
                            text:
                                ' invoice${state.sales.length == 1 ? '' : 's'} totalling ',
                          ),
                          TextSpan(
                            text: MoneyUtils.format(
                              total,
                              currencySymbol: currencySymbol,
                            ),
                            style: AppTypography.tabular(
                              theme.textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.md),
                  Expanded(
                    child: switch (state.status) {
                      SalesStatus.initial || SalesStatus.loading
                          when state.sales.isEmpty =>
                        const LoadingWidget(message: 'Loading sales...'),
                      SalesStatus.error when state.sales.isEmpty =>
                        ErrorStateWidget(
                          message:
                              state.errorMessage ?? 'Unable to load sales.',
                          onRetry: () => context.read<SalesBloc>().add(
                            const LoadSalesHistoryEvent(),
                          ),
                        ),
                      SalesStatus.empty ||
                      _ when state.sales.isEmpty => EmptyStateWidget(
                        icon: Icons.receipt_long_outlined,
                        title:
                            _searchController.text.isEmpty &&
                                state.paymentFilter == null
                            ? 'No sales yet'
                            : 'No matching invoices',
                        subtitle:
                            _searchController.text.isEmpty &&
                                state.paymentFilter == null
                            ? 'Completed sales from Point of Sale appear here.'
                            : 'Try a different search or payment type.',
                      ),
                      _ => _SalesTable(
                        sales: state.sales,
                        currencySymbol: currencySymbol,
                        wide: wide,
                      ),
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SalesTable extends StatelessWidget {
  const _SalesTable({
    required this.sales,
    required this.currencySymbol,
    required this.wide,
  });

  final List<SaleModel> sales;
  final String currencySymbol;
  final bool wide;

  static final _date = DateFormat('d MMM yyyy');
  static final _time = DateFormat('h:mm a');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TableCard(
      header: wide
          ? const Row(
              children: [
                SizedBox(width: 150, child: TableHeaderText('Date')),
                Expanded(child: TableHeaderText('Customer')),
                SizedBox(width: 230, child: TableHeaderText('Invoice')),
                SizedBox(width: 80, child: TableHeaderText('Items')),
                SizedBox(width: 120, child: TableHeaderText('Payment')),
                SizedBox(
                  width: 120,
                  child: TableHeaderText('Total', align: TextAlign.right),
                ),
              ],
            )
          : null,
      itemCount: sales.length,
      itemBuilder: (context, index) {
        final sale = sales[index];
        final d = DateTime.tryParse(sale.createdAt);
        final customer = sale.customerName ?? 'Walk-in customer';
        final amount = Text(
          MoneyUtils.format(
            sale.grandTotalMinor,
            currencySymbol: currencySymbol,
          ),
          textAlign: TextAlign.right,
          maxLines: 1,
          style: AppTypography.tabular(theme.textTheme.titleSmall),
        );

        final Widget row;
        if (wide) {
          row = Row(
            children: [
              SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d == null ? sale.createdAt : _date.format(d),
                      style: theme.textTheme.titleSmall,
                    ),
                    if (d != null)
                      Text(_time.format(d), style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    InitialsAvatar(
                      label: sale.customerName ?? 'Walk in',
                      size: 32,
                      circle: true,
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: sale.customerName == null
                              ? context.palette.textTertiary
                              : context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 230,
                child: Text(
                  sale.invoiceNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabular(theme.textTheme.bodySmall),
                ),
              ),
              SizedBox(
                width: 80,
                child: Text(
                  '${sale.totalItems}',
                  style: AppTypography.tabular(theme.textTheme.bodySmall),
                ),
              ),
              SizedBox(
                width: 120,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PaymentPill(sale.paymentMethod),
                ),
              ),
              SizedBox(width: 120, child: amount),
            ],
          );
        } else {
          row = Row(
            children: [
              InitialsAvatar(
                label: sale.customerName ?? 'Walk in',
                size: 38,
                circle: true,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (d != null) '${_date.format(d)}, ${_time.format(d)}',
                        '${sale.totalItems} item${sale.totalItems == 1 ? '' : 's'}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  amount,
                  const SizedBox(height: 2),
                  PaymentPill(sale.paymentMethod),
                ],
              ),
            ],
          );
        }

        return InkWell(
          onTap: () => showSaleDetailSheet(context, sale),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            child: row,
          ),
        );
      },
    );
  }
}
