import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/widgets/confirm_dialog.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/core/widgets/ui.dart';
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
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/sales/bloc/sales_event.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Point of Sale: one scan/search field, a product list, and the current
/// sale pinned to the right (tabs on phones).
class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  bool _isCameraActive = false;
  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();
    final defaultTaxBps =
        context.read<SettingsBloc>().state.settings?.defaultTaxRateBps ?? 0;
    context.read<PosBloc>().add(PosInitEvent(defaultTaxRateBps: defaultTaxBps));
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
          customerId: result.customerId,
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

  /// Enter in the scan field: a code-like value is looked up as a barcode;
  /// a name that narrows the list to one product adds that product.
  void _onScanSubmitted(String text, PosState state, bool allowNegative) {
    final looksLikeCode =
        RegExp(r'^[0-9]{6,}$').hasMatch(text) ||
        state.searchResults.any((p) => p.barcode == text);
    final bloc = context.read<PosBloc>();
    if (!looksLikeCode && state.searchResults.length == 1) {
      bloc.add(
        PosAddProductEvent(
          state.searchResults.first,
          allowNegativeStock: allowNegative,
        ),
      );
    } else {
      bloc.add(
        PosBarcodeScannedEvent(
          text,
          allowNegativeStock: allowNegative,
          fromCamera: false,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state.settings;
    final currencySymbol =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final allowNegative = settings?.allowNegativeStock ?? false;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Point of Sale',
        subtitle: 'Scan, search, or tap a product to add it',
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
                  content: Text('No product has barcode $missingCode'),
                  action: SnackBarAction(
                    label: 'Add product',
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
          final scanField = PosScannerPanel(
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
            onQueryChanged: (value) =>
                context.read<PosBloc>().add(PosSearchProductsEvent(value)),
            onSubmitted: (text) => _onScanSubmitted(text, state, allowNegative),
          );

          final productList = _ProductPicker(
            state: state,
            currencySymbol: currencySymbol,
            showHeader: isWide,
            onPick: (product) => context.read<PosBloc>().add(
              PosAddProductEvent(product, allowNegativeStock: allowNegative),
            ),
          );

          final cart = PosCartTable(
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
            onRemoveItem: (productId) =>
                context.read<PosBloc>().add(PosRemoveCartItemEvent(productId)),
          );

          final totals = PosTotalsPanel(
            state: state,
            currencySymbol: currencySymbol,
            onDiscountChanged: (discount) =>
                context.read<PosBloc>().add(PosUpdateDiscountEvent(discount)),
            onTaxRateChanged: (bps) =>
                context.read<PosBloc>().add(PosUpdateTaxRateEvent(bps)),
            onCheckout: () => _handleCheckout(state, currencySymbol),
          );

          final palette = context.palette;

          if (isWide) {
            final pad = width >= 1100 ? AppSpace.xxl : AppSpace.xl;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(pad, AppSpace.xl, pad, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        scanField,
                        const SizedBox(height: AppSpace.lg),
                        Expanded(child: productList),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: width >= 1280 ? 420 : 380,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(left: BorderSide(color: palette.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SaleHeader(
                        itemCount: state.totalItems,
                        onClear: state.isCartEmpty ? null : _handleClearCart,
                      ),
                      Divider(color: palette.border),
                      Expanded(child: cart),
                      Divider(color: palette.border),
                      totals,
                    ],
                  ),
                ),
              ],
            );
          }

          // Phones: scan field on top, then Cart / Products tabs.
          return DefaultTabController(
            length: 2,
            child: LayoutBuilder(
              builder: (context, viewport) {
                final top = Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.md,
                    AppSpace.lg,
                    0,
                  ),
                  child: scanField,
                );
                final tabBar = Row(
                  children: [
                    Expanded(
                      child: TabBar(
                        tabs: [
                          Tab(text: 'Cart · ${state.totalItems}'),
                          const Tab(text: 'Products'),
                        ],
                      ),
                    ),
                    if (!state.isCartEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpace.sm),
                        child: TextButton(
                          onPressed: _handleClearCart,
                          child: const Text('Clear'),
                        ),
                      ),
                  ],
                );
                final cartTab = LayoutBuilder(
                  builder: (context, c) {
                    final body = ColoredBox(
                      color: Theme.of(context).colorScheme.surface,
                      child: c.maxHeight < 360
                          ? SingleChildScrollView(
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: state.isCartEmpty ? 120 : 180,
                                    child: cart,
                                  ),
                                  Divider(color: palette.border),
                                  totals,
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                Expanded(child: cart),
                                Divider(color: palette.border),
                                totals,
                              ],
                            ),
                    );
                    return body;
                  },
                );
                final tabViews = TabBarView(
                  children: [
                    cartTab,
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        AppSpace.md,
                        AppSpace.lg,
                        AppSpace.md,
                      ),
                      child: productList,
                    ),
                  ],
                );

                // Keyboard or camera can squeeze the height; scroll then
                // instead of overflowing.
                if (viewport.maxHeight < 430) {
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        top,
                        const SizedBox(height: AppSpace.sm),
                        tabBar,
                        SizedBox(height: 360, child: tabViews),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    top,
                    const SizedBox(height: AppSpace.sm),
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

class _SaleHeader extends StatelessWidget {
  const _SaleHeader({required this.itemCount, required this.onClear});

  final int itemCount;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.md,
      ),
      child: Row(
        children: [
          IconBadge(
            icon: Icons.shopping_cart_rounded,
            color: context.palette.brand,
            size: 32,
          ),
          const SizedBox(width: AppSpace.md),
          Text('Current sale', style: theme.textTheme.titleMedium),
          const SizedBox(width: AppSpace.sm),
          AnimatedValueSwitcher(
            valueKey: itemCount,
            alignment: Alignment.centerLeft,
            child: Pill(
              label: itemCount == 0
                  ? 'Empty'
                  : '$itemCount item${itemCount == 1 ? '' : 's'}',
              color: itemCount == 0
                  ? context.palette.textTertiary
                  : context.palette.brand,
            ),
          ),
          const Spacer(),
          TextButton(onPressed: onClear, child: const Text('Clear')),
        ],
      ),
    );
  }
}

/// Product list for the POS: name and code, stock, price. Tap to add.
class _ProductPicker extends StatelessWidget {
  const _ProductPicker({
    required this.state,
    required this.currencySymbol,
    required this.onPick,
    required this.showHeader,
  });

  final PosState state;
  final String currencySymbol;
  final ValueChanged<ProductModel> onPick;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final products = state.searchResults;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            Container(
              color: palette.subtle.withValues(alpha: 0.6),
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
                AppSpace.md,
              ),
              child: const Row(
                children: [
                  SizedBox(width: 48),
                  Expanded(child: TableHeaderText('Product')),
                  SizedBox(width: 110, child: TableHeaderText('In stock')),
                  SizedBox(
                    width: 110,
                    child: TableHeaderText('Price', align: TextAlign.right),
                  ),
                  SizedBox(width: 48),
                ],
              ),
            ),
            Divider(color: palette.border),
          ],
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xl),
                      child: Text(
                        state.searchQuery.isEmpty
                            ? 'No products yet. Add some under Products.'
                            : 'Nothing matches "${state.searchQuery}".',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: products.length,
                    separatorBuilder: (_, _) => Divider(color: palette.border),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      final code = product.barcode ?? product.sku;
                      final row = InkWell(
                        onTap: () => onPick(product),
                        hoverColor: palette.brandSoft.withValues(alpha: 0.5),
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
                                    if (code != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        code,
                                        maxLines: 1,
                                        style: AppTypography.tabular(
                                          theme.textTheme.labelSmall,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: showHeader ? 110 : 84,
                                child: Align(
                                  alignment: showHeader
                                      ? Alignment.centerLeft
                                      : Alignment.centerRight,
                                  child: StockLevel(
                                    product: product,
                                    compact: true,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: showHeader ? 110 : 88,
                                child: Text(
                                  MoneyUtils.format(
                                    product.sellingPriceMinor,
                                    currencySymbol: currencySymbol,
                                  ),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  style: AppTypography.tabular(
                                    theme.textTheme.titleSmall,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.md),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: palette.brandSoft,
                                  borderRadius: BorderRadius.zero,
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: palette.brand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (index >= 14) return row;
                      return FadeSlideIn(
                        delay: Motion.stagger(index),
                        offset: const Offset(0, 10),
                        child: row,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
