import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:atlasims/core/widgets/empty_state_widget.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/inventory/bloc/inventory_event.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/bloc/product_state.dart';
import 'package:atlasims/features/product/widgets/product_card.dart';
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

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.select<SettingsBloc, String>(
      (bloc) => bloc.state.settings?.currencySymbol ?? 'Rs.',
    );

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Products',
        actions: [
          IconButton(
            tooltip: 'Scan barcode to search',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: _scanToSearch,
          ),
          IconButton(
            tooltip: 'Refresh products',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                context.read<ProductBloc>().add(const LoadProductsEvent()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.productNew),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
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
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by name, SKU, barcode, or brand...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  context
                                      .read<ProductBloc>()
                                      .add(const SearchProductsEvent(''));
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        setState(() {});
                        context
                            .read<ProductBloc>()
                            .add(SearchProductsEvent(value));
                      },
                    ),
                    const SizedBox(height: 10),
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
                      onStockFilterChanged: (stockFilter) {
                        context.read<ProductBloc>().add(
                              FilterProductsEvent(stockFilter: stockFilter),
                            );
                      },
                      onSortChanged: (sortBy) {
                        context.read<ProductBloc>().add(
                              FilterProductsEvent(sortBy: sortBy),
                            );
                      },
                      onReset: () {
                        _searchController.clear();
                        context
                            .read<ProductBloc>()
                            .add(const ResetProductFiltersEvent());
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: switch (state.status) {
                  ProductStatus.initial ||
                  ProductStatus.loading when state.products.isEmpty =>
                    const LoadingWidget(message: 'Loading products...'),
                  ProductStatus.error when state.products.isEmpty =>
                    ErrorStateWidget(
                      message:
                          state.errorMessage ?? 'Unable to load products.',
                      onRetry: () => context
                          .read<ProductBloc>()
                          .add(const LoadProductsEvent()),
                    ),
                  ProductStatus.empty || _ when state.products.isEmpty =>
                    EmptyStateWidget(
                      icon: Icons.inventory_2_outlined,
                      title: state.filter.hasActiveFilters
                          ? 'No matching products'
                          : 'No products yet',
                      subtitle: state.filter.hasActiveFilters
                          ? 'Try clearing your search or filters.'
                          : 'Add your first product with or without a barcode to start selling.',
                      actionLabel: state.filter.hasActiveFilters
                          ? 'Clear Filters'
                          : 'Add Product',
                      onAction: () {
                        if (state.filter.hasActiveFilters) {
                          _searchController.clear();
                          context
                              .read<ProductBloc>()
                              .add(const ResetProductFiltersEvent());
                          setState(() {});
                        } else {
                          context.push(AppRoutes.productNew);
                        }
                      },
                    ),
                  _ => ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: state.products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final product = state.products[index];
                        return ProductCard(
                          product: product,
                          currencySymbol: currencySymbol,
                          onTap: () {
                            if (product.id != null) {
                              context.push(AppRoutes.productDetail(product.id!));
                            }
                          },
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
