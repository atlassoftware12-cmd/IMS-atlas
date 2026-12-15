import 'dart:typed_data';

import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/customers/party_dialogs.dart';
import 'package:atlasims/features/sales/repositories/sales_local_data_source.dart';
import 'package:atlasims/features/sales/widgets/sale_detail_sheet.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

String _currency(BuildContext context) =>
    context.read<SettingsBloc>().state.settings?.currencySymbol ??
    AppConstants.defaultCurrencySymbol;

/// Customers and their udharo: who owes how much.
class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _service = sl<CustomersService>();
  final _search = TextEditingController();
  List<PartyModel>? _list;
  bool _owingOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload whenever this tab comes back into view.
    if (TickerMode.valuesOf(context).enabled && _list != null) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _service.list(
      query: _search.text,
      owingOnly: _owingOnly,
    );
    if (mounted) setState(() => _list = list);
  }

  Future<void> _add() async {
    final c = await showPartyForm(context, kind: 'customer');
    if (c == null) return;
    try {
      final saved = await _service.save(c);
      await _load();
      if (mounted) _open(saved);
    } catch (e) {
      if (mounted) context.showErrorSnackBar('$e');
    }
  }

  Future<void> _open(PartyModel c) async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerStatementPage(customerId: c.id!),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final currency = _currency(context);
    String money(int v) => MoneyUtils.format(v, currencySymbol: currency);
    final theme = Theme.of(context);
    final p = context.palette;
    final list = _list;
    final owed = list == null
        ? 0
        : list.fold<int>(
            0,
            (s, c) => s + (c.balanceMinor > 0 ? c.balanceMinor : 0),
          );

    return Scaffold(
      appBar: ModuleAppBar(
        title: 'Customers',
        subtitle: 'Udharo: who owes the shop',
        actions: [
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.person_add_alt_rounded, size: 18),
            label: const Text('Add customer'),
          ),
        ],
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: pagePadding(context),
              children: [
                PageBody(
                  maxWidth: 900,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpace.lg),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          border: Border(
                            top: BorderSide(color: p.brand, width: 3),
                            left: BorderSide(color: p.border),
                            right: BorderSide(color: p.border),
                            bottom: BorderSide(color: p.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TOTAL UDHARO',
                                    style: AppTypography.overline(
                                      p.textTertiary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    money(owed),
                                    style: AppTypography.tabular(
                                      theme.textTheme.headlineMedium,
                                    ).copyWith(color: p.brand),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              () {
                                final n = list
                                    .where((c) => c.balanceMinor > 0)
                                    .length;
                                return n == 1 ? '1 customer owes' : '$n customers owe';
                              }(),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _search,
                              decoration: const InputDecoration(
                                hintText: 'Search name or phone',
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                ),
                              ),
                              onChanged: (_) => _load(),
                            ),
                          ),
                          const SizedBox(width: AppSpace.md),
                          FilterChip(
                            label: const Text('Owes money'),
                            selected: _owingOnly,
                            onSelected: (v) {
                              setState(() => _owingOnly = v);
                              _load();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      if (list.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpace.xl),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline_rounded,
                                size: 40,
                                color: p.textTertiary,
                              ),
                              const SizedBox(height: AppSpace.sm),
                              Text(
                                _search.text.isEmpty && !_owingOnly
                                    ? 'No customers yet. Add one here, or choose '
                                          '"Credit" when taking payment in Point '
                                          'of Sale.'
                                    : 'No customers match.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        )
                      else
                        Material(
                          color: theme.colorScheme.surface,
                          shape: Border.fromBorderSide(BorderSide(color: p.border)),
                          child: Column(
                            children: [
                              for (final (i, c) in list.indexed) ...[
                                if (i > 0) Divider(height: 1, color: p.border),
                                ListTile(
                                  onTap: () => _open(c),
                                  leading: InitialsAvatar(label: c.name),
                                  title: Text(c.name),
                                  subtitle: c.phone == null
                                      ? null
                                      : Text(c.phone!),
                                  trailing: Text(
                                    c.balanceMinor == 0
                                        ? 'Clear'
                                        : c.balanceMinor > 0
                                        ? money(c.balanceMinor)
                                        : '${money(-c.balanceMinor)} advance',
                                    style:
                                        AppTypography.tabular(
                                          theme.textTheme.titleMedium,
                                        ).copyWith(
                                          color: c.balanceMinor > 0
                                              ? p.danger
                                              : p.textTertiary,
                                        ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// One customer's account: every credit bill, return and payment.
class CustomerStatementPage extends StatefulWidget {
  const CustomerStatementPage({super.key, required this.customerId});

  final int customerId;

  @override
  State<CustomerStatementPage> createState() => _CustomerStatementPageState();
}

class _CustomerStatementPageState extends State<CustomerStatementPage> {
  final _service = sl<CustomersService>();
  StatementModel? _st;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final st = await _service.statement(widget.customerId);
    if (mounted) setState(() => _st = st);
  }

  Future<void> _pay() async {
    final st = _st!;
    final input = await showPaymentForm(
      context,
      title: 'Payment from ${st.customer.name}',
      currencySymbol: _currency(context),
      suggestedMinor: st.balanceMinor,
    );
    if (input == null) return;
    await _service.recordPayment(
      customerId: widget.customerId,
      amountMinor: input.amountMinor,
      method: input.method,
      note: input.note,
    );
    await _load();
    if (mounted) context.showSuccessSnackBar('Payment saved.');
  }

  Future<void> _edit() async {
    final c = await showPartyForm(
      context,
      kind: 'customer',
      initial: _st!.customer,
    );
    if (c == null) return;
    await _service.save(c);
    _load();
  }

  Future<void> _delete() async {
    final st = _st!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${st.customer.name}?'),
        content: Text(
          st.balanceMinor != 0
              ? 'Their account is not settled. Deleting removes their '
                    'payment history; their bills stay in Sales.'
              : 'Their bills stay in Sales.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete customer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.delete(widget.customerId);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _openSale(int saleId) async {
    final sale = await sl<SalesLocalDataSource>().getSaleById(saleId);
    if (!mounted) return;
    await showSaleDetailSheet(context, sale);
    _load();
  }

  Future<void> _print() async {
    final st = _st!;
    final settings = context.read<SettingsBloc>().state.settings;
    final currency = _currency(context);
    final bytes = await statementPdf(
      st,
      storeName: settings?.storeName ?? AppConstants.defaultStoreName,
      storePhone: settings?.storePhone,
      currencySymbol: currency,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Statement-${st.customer.name.replaceAll(' ', '-')}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = _st;
    final currency = _currency(context);
    String money(int v) => MoneyUtils.format(v, currencySymbol: currency);
    final theme = Theme.of(context);
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: Text(st?.customer.name ?? 'Customer'),
        actions: [
          IconButton(
            tooltip: 'Share statement',
            onPressed: st == null ? null : _print,
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: st == null ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: st == null ? null : _delete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: st == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: pagePadding(context),
              children: [
                PageBody(
                  maxWidth: 900,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    st.balanceMinor >= 0 ? 'OWES' : 'ADVANCE',
                                    style: AppTypography.overline(
                                      p.textTertiary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    money(st.balanceMinor.abs()),
                                    style:
                                        AppTypography.tabular(
                                          theme.textTheme.headlineMedium,
                                        ).copyWith(
                                          color: st.balanceMinor > 0
                                              ? p.danger
                                              : p.positive,
                                        ),
                                  ),
                                  if (st.customer.phone != null ||
                                      st.customer.address != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        [
                                          if (st.customer.phone != null)
                                            st.customer.phone!,
                                          if (st.customer.address != null)
                                            st.customer.address!,
                                        ].join(' · '),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: _pay,
                              icon: const Icon(
                                Icons.payments_outlined,
                                size: 18,
                              ),
                              label: const Text('Record payment'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      SectionCard(
                        title: 'Account history',
                        subtitle: 'Newest first',
                        bodyPadding: EdgeInsets.zero,
                        child: st.entries.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpace.lg),
                                child: Text('No bills or payments yet.'),
                              )
                            : Column(
                                children: [
                                  for (final (i, e)
                                      in st.entries.indexed.toList().reversed)
                                    ListTile(
                                      onTap: e.saleId == null
                                          ? null
                                          : () => _openSale(e.saleId!),
                                      title: Text(e.title),
                                      subtitle: Text(
                                        [
                                          NepaliDate.both(e.at, withTime: true),
                                          if (e.note != null) e.note!,
                                        ].join('\n'),
                                      ),
                                      isThreeLine: true,
                                      trailing: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            e.chargeMinor - e.paidMinor > 0
                                                ? '+ ${money(e.chargeMinor - e.paidMinor)}'
                                                : e.chargeMinor - e.paidMinor <
                                                      0
                                                ? '- ${money(e.paidMinor - e.chargeMinor)}'
                                                : '—',
                                            style:
                                                AppTypography.tabular(
                                                  theme.textTheme.titleSmall,
                                                ).copyWith(
                                                  color:
                                                      e.chargeMinor >
                                                          e.paidMinor
                                                      ? p.danger
                                                      : p.positive,
                                                ),
                                          ),
                                          Text(
                                            'Bal ${money(st.runningBalances[i])}',
                                            style: AppTypography.tabular(
                                              theme.textTheme.bodySmall,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// A statement the customer can be sent (WhatsApp, Viber, print).
Future<Uint8List> statementPdf(
  StatementModel st, {
  required String storeName,
  String? storePhone,
  required String currencySymbol,
}) async {
  String money(int v) => MoneyUtils.format(v, currencySymbol: currencySymbol);
  const small = pw.TextStyle(fontSize: 8);
  final bold = pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold);
  final balances = st.runningBalances;
  final doc = pw.Document(title: 'Statement ${st.customer.name}');
  final format = ReceiptPaper.current.pageFormat;
  final children = <pw.Widget>[
    pw.Text(
      storeName.toUpperCase(),
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    ),
    if (storePhone != null && storePhone.isNotEmpty)
      pw.Text('Tel: $storePhone', textAlign: pw.TextAlign.center, style: small),
    pw.SizedBox(height: 4),
    pw.Text('ACCOUNT STATEMENT', textAlign: pw.TextAlign.center, style: bold),
    pw.Text(st.customer.name, textAlign: pw.TextAlign.center, style: bold),
    pw.Text(
      'Date: ${NepaliDate.both(DateTime.now())}',
      textAlign: pw.TextAlign.center,
      style: small,
    ),
    pw.Divider(thickness: 0.6),
    for (final (i, e) in st.entries.indexed)
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(child: pw.Text(e.title, style: bold)),
                pw.Text(
                  e.chargeMinor >= e.paidMinor
                      ? '+${money(e.chargeMinor - e.paidMinor)}'
                      : '-${money(e.paidMinor - e.chargeMinor)}',
                  style: small,
                ),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(NepaliDate.both(e.at), style: small),
                pw.Text('Bal ${money(balances[i])}', style: small),
              ],
            ),
          ],
        ),
      ),
    pw.Divider(thickness: 0.6),
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          st.balanceMinor >= 0 ? 'AMOUNT DUE' : 'ADVANCE',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          money(st.balanceMinor.abs()),
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ),
  ];
  // Rolls have no fixed height; sheets need splitting into pages.
  if (format.height == double.infinity) {
    doc.addPage(
      pw.Page(
        pageFormat: format,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  } else {
    doc.addPage(pw.MultiPage(pageFormat: format, build: (_) => children));
  }
  return doc.save();
}
