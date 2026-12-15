import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/reports/daily_report.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

/// Opens the day closing report over the current screen.
Future<void> openDailyReport(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(builder: (_) => const DailyReportPage()),
  );
}

/// End-of-day totals by payment method, refunds, and a cash drawer check.
class DailyReportPage extends StatefulWidget {
  const DailyReportPage({super.key});

  @override
  State<DailyReportPage> createState() => _DailyReportPageState();
}

class _DailyReportPageState extends State<DailyReportPage> {
  final _service = sl<DailyReportService>();
  final _opening = TextEditingController();
  final _counted = TextEditingController();
  DateTime _day = DateTime.now();
  DailyReport? _report;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _opening.dispose();
    _counted.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _service.build(_day);
    if (mounted) setState(() => _report = r);
  }

  void _shift(int days) {
    final next = _day.add(Duration(days: days));
    if (next.isAfter(DateTime.now())) return;
    setState(() {
      _day = next;
      _report = null;
    });
    _load();
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _day = picked;
      _report = null;
    });
    _load();
  }

  int? _parse(TextEditingController c) =>
      c.text.trim().isEmpty ? null : MoneyUtils.tryParseToMinorUnits(c.text);

  Future<void> _print(String storeName, String currency) async {
    final r = _report;
    if (r == null) return;
    try {
      final bytes = await _service.pdf(
        r,
        storeName: storeName,
        currencySymbol: currency,
        openingCashMinor: _parse(_opening),
        countedCashMinor: _parse(_counted),
      );
      await Printing.layoutPdf(
        name: 'Day-closing-${r.day.formattedDate}.pdf',
        format: ReceiptPaper.current.pageFormat,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (mounted) context.showErrorSnackBar('Print failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state.settings;
    final currency =
        settings?.currencySymbol ?? AppConstants.defaultCurrencySymbol;
    final storeName = settings?.storeName ?? AppConstants.defaultStoreName;
    String money(int v) => MoneyUtils.format(v, currencySymbol: currency);
    final theme = Theme.of(context);
    final p = context.palette;
    final r = _report;
    final today = DateUtils.isSameDay(_day, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Day closing'),
        actions: [
          IconButton(
            tooltip: 'Print',
            onPressed: r == null ? null : () => _print(storeName, currency),
            icon: const Icon(Icons.print_outlined),
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: pagePadding(context),
              children: [
                PageBody(
                  maxWidth: AppSpace.formMaxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous day',
                            onPressed: () => _shift(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: TextButton.icon(
                              onPressed: _pickDay,
                              icon: const Icon(Icons.event_outlined, size: 18),
                              label: Text(
                                today
                                    ? 'Today · ${NepaliDate.both(_day)}'
                                    : NepaliDate.both(_day),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next day',
                            onPressed: today ? null : () => _shift(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      SectionCard(
                        title: 'Sales',
                        child: Column(
                          children: [
                            _row(context, 'Bills', '${r.salesCount}'),
                            _row(context, 'Items sold', '${r.itemsSold}'),
                            _row(context, 'Discounts given',
                                money(r.discountMinor)),
                            _row(context, 'Tax collected', money(r.taxMinor)),
                            const Divider(),
                            _row(context, 'Sales total', money(r.grossMinor),
                                strong: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      SectionCard(
                        title: 'By payment method',
                        subtitle: 'Sales minus refunds',
                        child: Column(
                          children: [
                            for (final m in PaymentMethod.values)
                              _row(
                                context,
                                m == PaymentMethod.credit
                                    ? 'Credit (not yet paid)'
                                    : m.label,
                                money(r.netFor(m)),
                                note: (r.refundsByMethod[m] ?? 0) > 0
                                    ? '${money(r.salesByMethod[m] ?? 0)} sold, '
                                        '${money(r.refundsByMethod[m]!)} refunded'
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      SectionCard(
                        title: 'Returns',
                        child: Column(
                          children: [
                            _row(context, 'Refunds (${r.refundCount})',
                                '- ${money(r.refundsMinor)}'),
                            _row(context, 'Exchanges (${r.exchangeCount})',
                                money(r.exchangeCreditMinor),
                                note: 'Credit used on new bills'),
                            for (final ret in r.returns)
                              _row(
                                context,
                                '${ret.kind.label} · ${ret.invoiceNumber ?? ''}',
                                money(ret.amountMinor),
                                note: ret.items
                                    .map((i) => '${i.quantity} × ${i.productName}')
                                    .join(', '),
                                muted: true,
                              ),
                            const Divider(),
                            _row(context, 'Net sales', money(r.netMinor),
                                strong: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      SectionCard(
                        title: 'Cash drawer',
                        subtitle: 'Count the cash and compare',
                        child: StatefulBuilder(
                          builder: (context, setInner) {
                            final opening = _parse(_opening) ?? 0;
                            final expected = opening + r.cashExpectedMinor;
                            final counted = _parse(_counted);
                            final diff =
                                counted == null ? null : counted - expected;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _opening,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Cash at start of day',
                                    hintText: '0',
                                  ),
                                  onChanged: (_) => setInner(() {}),
                                ),
                                const SizedBox(height: AppSpace.sm),
                                if (r.collectionsMinor > 0)
                                  _row(context, 'Udharo collected',
                                      money(r.collectionsMinor),
                                      note: r.collectionsByMethod.entries
                                          .map((e) =>
                                              '${e.key.label} ${money(e.value)}')
                                          .join(', ')),
                                _row(context, 'Cash in today',
                                    money(r.cashExpectedMinor),
                                    note: 'Cash sales and udharo collected, '
                                        'minus cash refunds'),
                                _row(context, 'Should be in drawer',
                                    money(expected),
                                    strong: true),
                                const SizedBox(height: AppSpace.sm),
                                TextField(
                                  controller: _counted,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Cash counted in drawer',
                                  ),
                                  onChanged: (_) => setInner(() {}),
                                ),
                                if (diff != null) ...[
                                  const SizedBox(height: AppSpace.sm),
                                  Text(
                                    diff == 0
                                        ? 'Drawer matches.'
                                        : diff > 0
                                            ? 'Over by ${money(diff)}'
                                            : 'Short by ${money(-diff)}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      color: diff == 0
                                          ? p.positive
                                          : p.danger,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      FilledButton.icon(
                        onPressed: () => _print(storeName, currency),
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Print closing slip'),
                      ),
                      const SizedBox(height: AppSpace.xl),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String value, {
    String? note,
    bool strong = false,
    bool muted = false,
  }) {
    final theme = Theme.of(context);
    final style = strong
        ? theme.textTheme.titleMedium
        : muted
            ? theme.textTheme.bodySmall
            : theme.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: style),
                if (note != null && note.isNotEmpty)
                  Text(note, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(value, style: AppTypography.tabular(style)),
        ],
      ),
    );
  }
}
