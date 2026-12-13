import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/sales/bloc/sales_event.dart';
import 'package:atlasims/features/sales/bloc/sales_state.dart';
import 'package:atlasims/features/sales/widgets/sale_detail_sheet.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
      (b) => b.state.settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol,
    );

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Sales History',
        actions: [
          IconButton(
            tooltip: 'Refresh sales',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                context.read<SalesBloc>().add(const LoadSalesHistoryEvent()),
          ),
        ],
      ),
      body: BlocBuilder<SalesBloc, SalesState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by invoice # or customer...',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  context
                                      .read<SalesBloc>()
                                      .add(const SearchSalesEvent(''));
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        setState(() {});
                        context.read<SalesBloc>().add(SearchSalesEvent(value));
                      },
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: state.paymentFilter == null,
                            onSelected: (_) => context
                                .read<SalesBloc>()
                                .add(const FilterSalesPaymentEvent(null)),
                          ),
                          const SizedBox(width: 8),
                          for (final method in PaymentMethod.values) ...[
                            ChoiceChip(
                              label: Text(method.label),
                              selected: state.paymentFilter == method,
                              onSelected: (_) => context.read<SalesBloc>().add(
                                    FilterSalesPaymentEvent(
                                      state.paymentFilter == method
                                          ? null
                                          : method,
                                    ),
                                  ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: switch (state.status) {
                  SalesStatus.initial ||
                  SalesStatus.loading when state.sales.isEmpty =>
                    const LoadingWidget(message: 'Loading sales history...'),
                  SalesStatus.error when state.sales.isEmpty =>
                    ErrorStateWidget(
                      message: state.errorMessage ?? 'Unable to load sales.',
                      onRetry: () => context
                          .read<SalesBloc>()
                          .add(const LoadSalesHistoryEvent()),
                    ),
                  SalesStatus.empty || _ when state.sales.isEmpty =>
                    const EmptyStateWidget(
                      icon: Icons.receipt_long_outlined,
                      title: 'No sales recorded yet',
                      subtitle:
                          'Completed POS invoices will appear here automatically.',
                    ),
                  _ => ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: state.sales.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final sale = state.sales[index];
                        final dateStr =
                            DateTime.tryParse(sale.createdAt)?.formattedDateTime ??
                                sale.createdAt;
                        return Card(
                          child: ListTile(
                            title: Text(sale.invoiceNumber),
                            subtitle: Text(
                              '${sale.totalItems} items • ${sale.paymentMethod.label} • $dateStr',
                            ),
                            trailing: Text(
                              MoneyUtils.format(
                                sale.grandTotalMinor,
                                currencySymbol: currencySymbol,
                              ),
                              style: AppTypography.tabular(
                                Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            onTap: () => showSaleDetailSheet(context, sale),
                          ),
                        );
                      },
                    ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
