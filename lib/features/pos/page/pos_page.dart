import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/confirm_dialog.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_event.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/inventory/bloc/inventory_event.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_bloc.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_event.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_state.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/pos/repositories/invoice_pdf_service.dart';
import 'package:atlasims/features/pos/widgets/pos_cart_table.dart';
import 'package:atlasims/features/pos/widgets/pos_checkout_dialog.dart';
import 'package:atlasims/features/pos/widgets/pos_invoice_success_dialog.dart';
import 'package:atlasims/features/pos/widgets/pos_scanner_panel.dart';
import 'package:atlasims/features/pos/widgets/pos_totals_panel.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/sales/bloc/sales_event.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Primary supermarket-style POS Scan & Billing workspace.
class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final _searchController = TextEditingController();
  bool _isCameraActive = false;
  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();
    final defaultTaxBps =
        context.read<SettingsBloc>().state.settings?.defaultTaxRateBps ?? 0;
    context.read<PosBloc>().add(PosInitEvent(defaultTaxRateBps: defaultTaxBps));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _allowNegativeStock =>
      context.read<SettingsBloc>().state.settings?.allowNegativeStock ?? false;

  Future<void> _handleClearCart() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear Current Bill',
      message:
          'Remove all items from the current cart? Inventory stock will not be affected.',
      confirmLabel: 'Clear Cart',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      context.read<PosBloc>().add(const PosClearCartEvent());
    }
  }

  Future<void> _handleCheckout(PosState state, String currencySymbol) async {
    final result = await showPosCheckoutDialog(
      context,
      grandTotalMinor: state.grandTotalMinor,
      currencySymbol: currencySymbol,
    );
    if (result != null && mounted) {
      context.read<PosBloc>().add(
            PosCheckoutEvent(
              paidMinor: result.paidMinor,
              paymentMethod: result.paymentMethod,
              allowNegativeStock: _allowNegativeStock,
              customerName: result.customerName,
              notes: result.notes,
            ),
          );
    }
  }

  Future<void> _showCompletedSaleDialog(SaleModel sale) async {
    if (_dialogShowing || !mounted) return;
    _dialogShowing = true;

    final settings = context.read<SettingsBloc>().state.settings;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final pdfService = sl<InvoicePdfService>();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PosInvoiceSuccessDialog(
        sale: sale,
        currencySymbol: currencySymbol,
        onPrintInvoice: () async {
          try {
            await pdfService.printInvoice(
              sale: sale,
              storeName: storeName,
              storeAddress: settings?.storeAddress,
              storePhone: settings?.storePhone,
              currencySymbol: currencySymbol,
            );
          } catch (error) {
            if (mounted) {
              context.showErrorSnackBar('Print failed: $error');
            }
          }
        },
        onSavePdf: () async {
          try {
            final path = await pdfService.saveInvoicePdf(
              sale: sale,
              storeName: storeName,
              storeAddress: settings?.storeAddress,
              storePhone: settings?.storePhone,
              currencySymbol: currencySymbol,
            );
            if (mounted) {
              context.showSuccessSnackBar('Saved invoice PDF to $path');
            }
          } catch (error) {
            if (mounted) {
              context.showErrorSnackBar('Save PDF failed: $error');
            }
          }
        },
        onNewBill: () {
          Navigator.of(dialogContext).pop();
          context.read<PosBloc>().add(const PosStartNewBillEvent());
        },
      ),
    );
    _dialogShowing = false;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state.settings;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final allowNegative = settings?.allowNegativeStock ?? false;

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'POS / Scan & Billing',
        actions: [
          IconButton(
            tooltip: _isCameraActive ? 'Hide camera' : 'Open camera scanner',
            icon: Icon(
              _isCameraActive
                  ? Icons.videocam_off_outlined
                  : Icons.qr_code_scanner,
            ),
            onPressed: () => setState(() => _isCameraActive = !_isCameraActive),
          ),
        ],
      ),
      body: BlocConsumer<PosBloc, PosState>(
        listener: (context, state) {
          if (state.status == PosStatus.checkoutSuccess &&
              state.completedSale != null) {
            // Sync dependent modules right after checkout commits.
            context.read<ProductBloc>().add(const LoadProductsEvent());
            context.read<InventoryBloc>().add(const LoadInventoryEvent());
            context.read<SalesBloc>().add(const LoadSalesHistoryEvent());
            context.read<DashboardBloc>().add(const LoadDashboardEvent());
            _showCompletedSaleDialog(state.completedSale!);
          } else if (state.unmatchedBarcode != null) {
            final missingCode = state.unmatchedBarcode!;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('Barcode "$missingCode" not found.'),
                  backgroundColor: Theme.of(context).colorScheme.error,
                  action: SnackBarAction(
                    label: 'Add Product',
                    textColor: Colors.white,
                    onPressed: () {
                      context.push(
                        '${AppRoutes.productNew}?barcode=${Uri.encodeComponent(missingCode)}',
                      );
                    },
                  ),
                ),
              );
            context.read<PosBloc>().add(const PosClearFeedbackEvent());
          } else if (state.errorMessage != null) {
            context.showErrorSnackBar(state.errorMessage!);
            context.read<PosBloc>().add(const PosClearFeedbackEvent());
          }
        },
        builder: (context, state) {
          final isWide = MediaQuery.sizeOf(context).width >= 900;

          final catalogPane = Column(
            children: [
              PosScannerPanel(
                isCameraActive: _isCameraActive,
                onToggleCamera: () =>
                    setState(() => _isCameraActive = !_isCameraActive),
                onBarcodeDetected: (barcode, {required bool fromCamera}) {
                  context.read<PosBloc>().add(
                        PosBarcodeScannedEvent(
                          barcode,
                          allowNegativeStock: allowNegative,
                          fromCamera: fromCamera,
                        ),
                      );
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search products by name, SKU, or barcode...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            context
                                .read<PosBloc>()
                                .add(const PosSearchProductsEvent(''));
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() {});
                  context.read<PosBloc>().add(PosSearchProductsEvent(value));
                },
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Card(
                  child: state.searchResults.isEmpty
                      ? const Center(
                          child: Text('No matching products found.'),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: state.searchResults.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final product = state.searchResults[index];
                            final stockColor = product.isOutOfStock
                                ? AppColors.danger
                                : product.isLowStock
                                    ? AppColors.warning
                                    : AppColors.success;

                            return ListTile(
                              dense: true,
                              title: Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                [
                                  if (product.barcode != null) product.barcode!,
                                  'Stock: ${product.stockQuantity} ${product.unit}',
                                ].join(' • '),
                                style: TextStyle(color: stockColor),
                              ),
                              trailing: Text(
                                MoneyUtils.format(
                                  product.sellingPriceMinor,
                                  currencySymbol: currencySymbol,
                                ),
                                style: AppTypography.tabular(
                                  Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                              onTap: () => context.read<PosBloc>().add(
                                    PosAddProductEvent(
                                      product,
                                      allowNegativeStock: allowNegative,
                                    ),
                                  ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );

          final billingPane = LayoutBuilder(
            builder: (context, constraints) {
              final cartCard = Card(
                clipBehavior: Clip.antiAlias,
                child: PosCartTable(
                  items: state.cartItems,
                  currencySymbol: currencySymbol,
                  onQuantityChanged: (productId, qty) {
                    context.read<PosBloc>().add(
                          PosUpdateQuantityEvent(
                            productId: productId,
                            quantity: qty,
                            allowNegativeStock: allowNegative,
                          ),
                        );
                  },
                  onRemoveItem: (productId) {
                    context
                        .read<PosBloc>()
                        .add(PosRemoveCartItemEvent(productId));
                  },
                ),
              );

              final totalsPanel = PosTotalsPanel(
                state: state,
                currencySymbol: currencySymbol,
                onDiscountChanged: (discount) => context
                    .read<PosBloc>()
                    .add(PosUpdateDiscountEvent(discount)),
                onTaxRateChanged: (bps) =>
                    context.read<PosBloc>().add(PosUpdateTaxRateEvent(bps)),
                onClearCart: _handleClearCart,
                onCheckout: () => _handleCheckout(state, currencySymbol),
              );

              // When vertical space is constrained (mobile with camera or keyboard open),
              // allow the billing pane to scroll smoothly rather than overflowing.
              if (constraints.maxHeight < 340) {
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(
                        height: state.cartItems.isEmpty ? 130 : 180,
                        child: cartCard,
                      ),
                      const SizedBox(height: 8),
                      totalsPanel,
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  Expanded(child: cartCard),
                  const SizedBox(height: 10),
                  totalsPanel,
                ],
              );
            },
          );

          if (isWide) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(flex: 5, child: catalogPane),
                  const SizedBox(width: 12),
                  Expanded(flex: 6, child: billingPane),
                ],
              ),
            );
          }

          // Compact mobile layout: scanner + quick search + active cart + totals.
          return DefaultTabController(
            length: 2,
            child: LayoutBuilder(
              builder: (context, viewportConstraints) {
                final scannerWidget = Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: PosScannerPanel(
                    isCameraActive: _isCameraActive,
                    onToggleCamera: () =>
                        setState(() => _isCameraActive = !_isCameraActive),
                    onBarcodeDetected: (barcode, {required bool fromCamera}) {
                      context.read<PosBloc>().add(
                            PosBarcodeScannedEvent(
                              barcode,
                              allowNegativeStock: allowNegative,
                              fromCamera: fromCamera,
                            ),
                          );
                    },
                  ),
                );

                final tabBar = TabBar(
                  tabs: [
                    Tab(text: 'Cart (${state.totalItems})'),
                    const Tab(text: 'Find Products'),
                  ],
                );

                final tabViews = TabBarView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: billingPane,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          TextField(
                            controller: _searchController,
                            decoration: const InputDecoration(
                              hintText: 'Search name, SKU, or barcode...',
                              prefixIcon: Icon(Icons.search),
                              isDense: true,
                            ),
                            onChanged: (value) => context
                                .read<PosBloc>()
                                .add(PosSearchProductsEvent(value)),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Card(
                              child: ListView.separated(
                                itemCount: state.searchResults.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final p = state.searchResults[index];
                                  return ListTile(
                                    title: Text(p.name),
                                    subtitle: Text(
                                      'Stock: ${p.stockQuantity} ${p.unit}',
                                    ),
                                    trailing: Text(
                                      MoneyUtils.format(
                                        p.sellingPriceMinor,
                                        currencySymbol: currencySymbol,
                                      ),
                                    ),
                                    onTap: () => context.read<PosBloc>().add(
                                          PosAddProductEvent(
                                            p,
                                            allowNegativeStock: allowNegative,
                                          ),
                                        ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                // If keyboard or camera squeezes height below 430dp, allow full scrolling
                // so the mobile POS page never throws a bottom RenderFlex overflow.
                if (viewportConstraints.maxHeight < 430) {
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        scannerWidget,
                        tabBar,
                        SizedBox(height: 360, child: tabViews),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    scannerWidget,
                    tabBar,
                    Expanded(child: tabViews),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
