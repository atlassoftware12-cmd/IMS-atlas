import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/customers/party_dialogs.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/purchases/purchases_service.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

String _currency(BuildContext context) =>
    context.read<SettingsBloc>().state.settings?.currencySymbol ??
    AppConstants.defaultCurrencySymbol;

/// Stock bought from suppliers, and suppliers with what the shop owes them.
class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});

  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> {
  final _service = sl<PurchasesService>();
  List<PurchaseModel>? _purchases;
  List<PartyModel>? _suppliers;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled && _purchases != null) _load();
  }

  Future<void> _load() async {
    final p = await _service.purchases();
    final s = await _service.suppliers();
    if (mounted) {
      setState(() {
        _purchases = p;
        _suppliers = s;
      });
    }
  }

  Future<void> _newPurchase() async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => const NewPurchasePage()),
    );
    if (saved == true) {
      await _load();
      if (mounted) context.read<ProductBloc>().add(const LoadProductsEvent());
    }
  }

  Future<void> _addSupplier() async {
    final s = await showPartyForm(context, kind: 'supplier');
    if (s == null) return;
    await _service.saveSupplier(s);
    _load();
  }

  Future<void> _supplierActions(PartyModel s) async {
    final currency = _currency(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(s.name, style: Theme.of(ctx).textTheme.titleMedium),
              subtitle: Text(
                s.balanceMinor > 0
                    ? 'You owe ${MoneyUtils.format(s.balanceMinor, currencySymbol: currency)}'
                    : 'Nothing owed',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Record payment to supplier'),
              onTap: () => Navigator.pop(ctx, 'pay'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit supplier'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Delete supplier'),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'pay':
        final input = await showPaymentForm(
          context,
          title: 'Payment to ${s.name}',
          currencySymbol: currency,
          suggestedMinor: s.balanceMinor,
        );
        if (input == null) return;
        await _service.paySupplier(
          supplierId: s.id!,
          amountMinor: input.amountMinor,
          method: input.method,
          note: input.note,
        );
      case 'edit':
        final edited =
            await showPartyForm(context, kind: 'supplier', initial: s);
        if (edited == null) return;
        await _service.saveSupplier(edited);
      case 'delete':
        await _service.deleteSupplier(s.id!);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final currency = _currency(context);
    String money(int v) => MoneyUtils.format(v, currencySymbol: currency);
    final theme = Theme.of(context);
    final p = context.palette;
    final purchases = _purchases;
    final suppliers = _suppliers;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: ModuleAppBar(
          title: 'Purchases',
          subtitle: 'Stock bought from suppliers',
          actions: [
            FilledButton.icon(
              onPressed: _newPurchase,
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
              label: const Text('New purchase'),
            ),
          ],
          bottom: const TabBar(
            tabs: [Tab(text: 'Purchases'), Tab(text: 'Suppliers')],
          ),
        ),
        body: purchases == null || suppliers == null
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  ListView(
                    padding: pagePadding(context),
                    children: [
                      PageBody(
                        maxWidth: 900,
                        child: purchases.isEmpty
                            ? _empty(
                                context,
                                Icons.local_shipping_outlined,
                                'No purchases yet. When stock arrives, tap '
                                '"New purchase": stock goes up and cost '
                                'prices update.',
                              )
                            : _box(context, [
                                for (final pu in purchases)
                                  ExpansionTile(
                                    title: Text(
                                      pu.supplierName ?? 'No supplier',
                                    ),
                                    subtitle: Text(
                                      [
                                        NepaliDate.both(pu.createdAt),
                                        if (pu.billNumber != null)
                                          'Bill ${pu.billNumber}',
                                        '${pu.totalItems} items',
                                      ].join(' · '),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          money(pu.totalMinor),
                                          style: AppTypography.tabular(
                                            theme.textTheme.titleSmall,
                                          ),
                                        ),
                                        if (pu.dueMinor > 0)
                                          Text(
                                            '${money(pu.dueMinor)} due',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(color: p.danger),
                                          ),
                                      ],
                                    ),
                                    children: [
                                      for (final it in pu.items)
                                        ListTile(
                                          dense: true,
                                          title: Text(it.productName),
                                          subtitle: Text(
                                            '${it.quantity} × ${money(it.unitCostMinor)}',
                                          ),
                                          trailing: Text(
                                            money(it.lineTotalMinor),
                                            style: AppTypography.tabular(null),
                                          ),
                                        ),
                                    ],
                                  ),
                              ]),
                      ),
                    ],
                  ),
                  ListView(
                    padding: pagePadding(context),
                    children: [
                      PageBody(
                        maxWidth: 900,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: _addSupplier,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Add supplier'),
                              ),
                            ),
                            const SizedBox(height: AppSpace.md),
                            if (suppliers.isEmpty)
                              _empty(
                                context,
                                Icons.storefront_outlined,
                                'No suppliers yet. Add the wholesalers and '
                                'distributors you buy from.',
                              )
                            else
                              _box(context, [
                                for (final s in suppliers)
                                  ListTile(
                                    onTap: () => _supplierActions(s),
                                    leading: InitialsAvatar(label: s.name),
                                    title: Text(s.name),
                                    subtitle:
                                        s.phone == null ? null : Text(s.phone!),
                                    trailing: Text(
                                      s.balanceMinor > 0
                                          ? 'You owe ${money(s.balanceMinor)}'
                                          : 'Clear',
                                      style: AppTypography.tabular(
                                        theme.textTheme.titleSmall,
                                      ).copyWith(
                                        color: s.balanceMinor > 0
                                            ? p.danger
                                            : p.textTertiary,
                                      ),
                                    ),
                                  ),
                              ]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _box(BuildContext context, List<Widget> children) {
    final p = context.palette;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: Border.fromBorderSide(BorderSide(color: p.border)),
      child: Column(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) Divider(height: 1, color: p.border),
            c,
          ],
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, IconData icon, String text) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        children: [
          Icon(icon, size: 40, color: p.textTertiary),
          const SizedBox(height: AppSpace.sm),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _Line {
  _Line(this.product)
      : qty = TextEditingController(text: '1'),
        cost = TextEditingController(
          text: product.purchasePriceMinor == 0
              ? ''
              : MoneyUtils.toMajorUnits(product.purchasePriceMinor)
                  .toStringAsFixed(product.purchasePriceMinor % 100 == 0 ? 0 : 2),
        );

  final ProductModel product;
  final TextEditingController qty;
  final TextEditingController cost;

  int get quantity => int.tryParse(qty.text.trim()) ?? 0;
  int get unitCostMinor => MoneyUtils.tryParseToMinorUnits(cost.text) ?? 0;
  int get totalMinor => quantity * unitCostMinor;

  void dispose() {
    qty.dispose();
    cost.dispose();
  }
}

/// Record stock that arrived: supplier, items, quantities and costs.
class NewPurchasePage extends StatefulWidget {
  const NewPurchasePage({super.key});

  @override
  State<NewPurchasePage> createState() => _NewPurchasePageState();
}

class _NewPurchasePageState extends State<NewPurchasePage> {
  final _service = sl<PurchasesService>();
  final _products = sl<ProductLocalDataSource>();
  final _supplierText = TextEditingController();
  final _bill = TextEditingController();
  final _paid = TextEditingController(text: '0');
  final _notes = TextEditingController();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _supplierFocus = FocusNode();
  final List<_Line> _lines = [];
  PartyModel? _supplier;
  bool _updateCost = true;
  bool _saving = false;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    _supplierText.dispose();
    _bill.dispose();
    _paid.dispose();
    _notes.dispose();
    _search.dispose();
    _searchFocus.dispose();
    _supplierFocus.dispose();
    super.dispose();
  }

  int get _total => _lines.fold(0, (s, l) => s + l.totalMinor);

  void _add(ProductModel p) {
    final existing = _lines.where((l) => l.product.id == p.id).firstOrNull;
    setState(() {
      if (existing != null) {
        existing.qty.text = '${existing.quantity + 1}';
      } else {
        _lines.add(_Line(p));
      }
    });
    _search.clear();
  }

  Future<void> _scan() async {
    final code = await showSingleBarcodeScannerSheet(context);
    if (code == null || !mounted) return;
    try {
      _add(await _products.getProductByBarcode(code));
    } catch (_) {
      if (mounted) {
        context.showErrorSnackBar(
          'No product with barcode $code. Add it in Products first.',
        );
      }
    }
  }

  Future<void> _save() async {
    if (_lines.isEmpty) {
      context.showErrorSnackBar('Add the items that arrived.');
      return;
    }
    if (_lines.any((l) => l.quantity <= 0)) {
      context.showErrorSnackBar('Every item needs a quantity above zero.');
      return;
    }
    final paid = MoneyUtils.tryParseToMinorUnits(_paid.text) ?? 0;
    setState(() => _saving = true);
    try {
      var supplier = _supplier;
      final typed = _supplierText.text.trim();
      if (supplier == null && typed.isNotEmpty) {
        supplier = await _service.saveSupplier(PartyModel(name: typed));
      }
      await _service.createPurchase(
        supplier: supplier,
        billNumber: _bill.text,
        lines: [
          for (final l in _lines)
            (product: l.product, quantity: l.quantity, unitCostMinor: l.unitCostMinor),
        ],
        paidMinor: paid,
        notes: _notes.text,
        updateCost: _updateCost,
      );
      if (!mounted) return;
      context.showSuccessSnackBar('Purchase saved. Stock updated.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      context.showErrorSnackBar(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = _currency(context);
    String money(int v) => MoneyUtils.format(v, currencySymbol: currency);
    final theme = Theme.of(context);
    final p = context.palette;
    final total = _total;
    final paid = MoneyUtils.tryParseToMinorUnits(_paid.text) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('New purchase')),
      body: ListView(
        padding: pagePadding(context),
        children: [
          PageBody(
            maxWidth: 900,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: 'Supplier',
                  child: Column(
                    children: [
                      RawAutocomplete<PartyModel>(
                        textEditingController: _supplierText,
                        focusNode: _supplierFocus,
                        displayStringForOption: (s) => s.name,
                        optionsBuilder: (v) async => v.text.trim().isEmpty
                            ? const <PartyModel>[]
                            : (await _service.suppliers(query: v.text)).take(6),
                        onSelected: (s) => setState(() => _supplier = s),
                        fieldViewBuilder: (context, c, f, _) => TextField(
                          controller: c,
                          focusNode: f,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Supplier (optional)',
                            hintText: 'Type to find, or a new name',
                            helperText: _supplier == null && c.text.trim().isNotEmpty
                                ? 'New supplier: will be added'
                                : null,
                          ),
                          onChanged: (t) => setState(() {
                            if (_supplier != null && t.trim() != _supplier!.name) {
                              _supplier = null;
                            }
                          }),
                        ),
                        optionsViewBuilder: (context, onSelect, options) =>
                            Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 240,
                                maxWidth: 360,
                              ),
                              child: ListView(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                children: [
                                  for (final s in options)
                                    ListTile(
                                      dense: true,
                                      title: Text(s.name),
                                      onTap: () => onSelect(s),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _bill,
                        decoration: const InputDecoration(
                          labelText: 'Supplier bill number (optional)',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                SectionCard(
                  title: 'Items received',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: RawAutocomplete<ProductModel>(
                              textEditingController: _search,
                              focusNode: _searchFocus,
                              displayStringForOption: (p) => p.name,
                              optionsBuilder: (v) async => v.text.trim().isEmpty
                                  ? const <ProductModel>[]
                                  : (await _products.getProducts(
                                      ProductFilter(searchQuery: v.text),
                                    )).take(8),
                              onSelected: _add,
                              fieldViewBuilder: (context, c, f, _) => TextField(
                                controller: c,
                                focusNode: f,
                                decoration: const InputDecoration(
                                  hintText: 'Search product name, SKU or barcode',
                                  prefixIcon:
                                      Icon(Icons.search_rounded, size: 20),
                                ),
                              ),
                              optionsViewBuilder: (context, onSelect, options) =>
                                  Align(
                                alignment: Alignment.topLeft,
                                child: Material(
                                  elevation: 4,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 300,
                                      maxWidth: 420,
                                    ),
                                    child: ListView(
                                      shrinkWrap: true,
                                      padding: EdgeInsets.zero,
                                      children: [
                                        for (final pr in options)
                                          ListTile(
                                            dense: true,
                                            title: Text(pr.name),
                                            subtitle: Text(
                                              'In stock ${pr.stockQuantity} · '
                                              'cost ${money(pr.purchasePriceMinor)}',
                                            ),
                                            onTap: () => onSelect(pr),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (cameraScanningSupported) ...[
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              tooltip: 'Scan barcode',
                              onPressed: _scan,
                              icon: const Icon(Icons.qr_code_scanner_rounded),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      if (_lines.isEmpty)
                        Text(
                          'Search or scan the products that arrived.',
                          style: theme.textTheme.bodySmall,
                        ),
                      for (final l in _lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.product.name,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    Text(
                                      'Line ${money(l.totalMinor)}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 70,
                                child: TextField(
                                  controller: l.qty,
                                  keyboardType: TextInputType.number,
                                  decoration:
                                      const InputDecoration(labelText: 'Qty'),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 100,
                                child: TextField(
                                  controller: l.cost,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Cost each',
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove',
                                onPressed: () => setState(() {
                                  _lines.remove(l);
                                  l.dispose();
                                }),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _updateCost,
                        onChanged: (v) => setState(() => _updateCost = v ?? true),
                        title: const Text('Update cost prices'),
                        subtitle: const Text(
                          'Profit reports then use what you paid this time.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                SectionCard(
                  title: 'Payment',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Bill total', style: theme.textTheme.titleMedium),
                          Text(
                            money(total),
                            style: AppTypography.tabular(
                              theme.textTheme.headlineSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _paid,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Paid now ($currency)',
                                helperText: total - paid > 0
                                    ? '${money(total - paid)} stays due to '
                                        'the supplier'
                                    : null,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => setState(() {
                              _paid.text = MoneyUtils.toMajorUnits(total)
                                  .toStringAsFixed(total % 100 == 0 ? 0 : 2);
                            }),
                            child: const Text('Paid in full'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notes,
                        decoration:
                            const InputDecoration(labelText: 'Note (optional)'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _lines.isEmpty ? 'Save purchase' : 'Save purchase · ${money(total)}',
                  ),
                ),
                if (paid > total && total > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Paid is more than the bill total.',
                      style: theme.textTheme.bodySmall?.copyWith(color: p.danger),
                    ),
                  ),
                const SizedBox(height: AppSpace.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
