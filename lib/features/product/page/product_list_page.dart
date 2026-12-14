import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/inventory/bloc/inventory_event.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/widgets/product_filter_bar.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Main product catalog page with search, category/stock filters, and sorting.
class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _scanToSearch() async {
    final code = await showSingleBarcodeScannerSheet(
      context,
      title: 'Scan Barcode to Find Product',
    );
    if (code != null && mounted) {
      _searchController.text = code;
      context.read<ProductBloc>().add(SearchProductsEvent(code));
    }
  }

  void _resetFilters() {
    _searchController.clear();
    context.read<ProductBloc>().add(const ResetProductFiltersEvent());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.select<SettingsBloc, String>(
      (bloc) => bloc.state.settings?.currencySymbol ?? 'Rs.',
    );
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width < 600;
    final count = context.select<ProductBloc, int>(
      (b) => b.state.products.length,
    );

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Products',
        subtitle: '$count product${count == 1 ? '' : 's'} in catalog',
        actions: [
          IconButton(
            tooltip: 'Scan barcode to search',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: _scanToSearch,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                context.read<ProductBloc>().add(const LoadProductsEvent()),
          ),
          if (!isPhone) ...[
            const SizedBox(width: AppSpace.sm),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.productNew),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add product'),
            ),
          ],
        ],
      ),
      floatingActionButton: isPhone
          ? FloatingActionButton(
              tooltip: 'Add product',
              onPressed: () => context.push(AppRoutes.productNew),
              child: const Icon(Icons.add_rounded),
            )
          : null,
      body: BlocConsumer<ProductBloc, ProductState>(
        listener: (context, state) {
          if (state.actionMessage != null) {
            context.showSuccessSnackBar(state.actionMessage!);
            context.read<DashboardBloc>().add(const LoadDashboardEvent());
            context.read<InventoryBloc>().add(const LoadInventoryEvent());
            context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
          } else if (state.actionError != null) {
            context.showErrorSnackBar(state.actionError!);
            context.read<ProductBloc>().add(const ClearProductFeedbackEvent());
          }
        },
        builder: (context, state) {
          final pad = pagePadding(context, top: AppSpace.lg);
          return Padding(
            padding: pad.copyWith(bottom: 0),
            child: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, SKU, barcode or brand',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                context.read<ProductBloc>().add(
                                  const SearchProductsEvent(''),
                                );
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {});
                      context.read<ProductBloc>().add(
                        SearchProductsEvent(value),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpace.md),
                  ProductFilterBar(
                    categories: state.categories,
                    filter: state.filter,
                    onCategoryChanged: (categoryId) {
                      context.read<ProductBloc>().add(
                        FilterProductsEvent(
                          categoryId: categoryId,
                          clearCategory: categoryId == null,
                        ),
                      );
                    },
                    onStockFilterChanged: (stockFilter) => context
                        .read<ProductBloc>()
                        .add(FilterProductsEvent(stockFilter: stockFilter)),
                    onSortChanged: (sortBy) => context.read<ProductBloc>().add(
                      FilterProductsEvent(sortBy: sortBy),
                    ),
                    onReset: _resetFilters,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Expanded(
                    child: switch (state.status) {
                      ProductStatus.initial || ProductStatus.loading
                          when state.products.isEmpty =>
                        const LoadingWidget(message: 'Loading products...'),
                      ProductStatus.error when state.products.isEmpty =>
                        ErrorStateWidget(
                          message:
                              state.errorMessage ?? 'Unable to load products.',
                          onRetry: () => context.read<ProductBloc>().add(
                            const LoadProductsEvent(),
                          ),
                        ),
                      ProductStatus.empty ||
                      _ when state.products.isEmpty => EmptyStateWidget(
                        icon: state.filter.hasActiveFilters
                            ? Icons.search_off_rounded
                            : Icons.sell_outlined,
                        title: state.filter.hasActiveFilters
                            ? 'No matching products'
                            : 'No products yet',
                        subtitle: state.filter.hasActiveFilters
                            ? 'Try a different search or clear the filters.'
                            : 'Add your first product to start selling. '
                                  'A barcode is optional.',
                        actionLabel: state.filter.hasActiveFilters
                            ? 'Clear filters'
                            : 'Add product',
                        onAction: () {
                          if (state.filter.hasActiveFilters) {
                            _resetFilters();
                          } else {
                            context.push(AppRoutes.productNew);
                          }
                        },
                      ),
                      _ => _ProductTable(
                        products: state.products,
                        currencySymbol: currencySymbol,
                        wide: width >= 900,
                        bottomPadding: isPhone ? 88 : 0,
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

class _ProductTable extends StatelessWidget {
  const _ProductTable({
    required this.products,
    required this.currencySymbol,
    required this.wide,
    required this.bottomPadding,
  });

  final List<ProductModel> products;
  final String currencySymbol;
  final bool wide;
  final double bottomPadding;

  static const double _barcodeW = 170;
  static const double _stockW = 120;
  static const double _priceW = 110;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TableCard(
      bottomPadding: bottomPadding,
      header: wide
          ? const Row(
              children: [
                SizedBox(width: 52),
                Expanded(child: TableHeaderText('Product')),
                SizedBox(width: _barcodeW, child: TableHeaderText('Barcode')),
                SizedBox(width: _stockW, child: TableHeaderText('Stock')),
                SizedBox(
                  width: _priceW,
                  child: TableHeaderText('Price', align: TextAlign.right),
                ),
              ],
            )
          : null,
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final meta = [
          ?product.categoryName,
          if (product.sku != null) product.sku!,
          if (!wide && product.barcode != null) product.barcode!,
        ].join(' · ');
        final price = Text(
          MoneyUtils.format(
            product.sellingPriceMinor,
            currencySymbol: currencySymbol,
          ),
          textAlign: TextAlign.right,
          maxLines: 1,
          style: AppTypography.tabular(theme.textTheme.titleSmall),
        );

        return InkWell(
          onTap: product.id == null
              ? null
              : () => context.push(AppRoutes.productDetail(product.id!)),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            child: Row(
              children: [
                InitialsAvatar(
                  label: product.name,
                  colorKey: product.categoryName,
                  size: 40,
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (wide) ...[
                  SizedBox(
                    width: _barcodeW,
                    child: Text(
                      product.barcode ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabular(theme.textTheme.bodySmall),
                    ),
                  ),
                  SizedBox(
                    width: _stockW,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StockLevel(product: product),
                    ),
                  ),
                  SizedBox(width: _priceW, child: price),
                ] else ...[
                  const SizedBox(width: AppSpace.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      price,
                      const SizedBox(height: 2),
                      StockLevel(product: product, compact: true),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
