import 'package:atlasims/core/demo/sample_data_service.dart';
import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/core/widgets/app_restarter.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';

/// Settings: which paper the receipt printer uses.
class ReceiptPrinterCard extends StatefulWidget {
  const ReceiptPrinterCard({super.key});

  @override
  State<ReceiptPrinterCard> createState() => _ReceiptPrinterCardState();
}

class _ReceiptPrinterCardState extends State<ReceiptPrinterCard> {
  final _prefs = sl<PreferencesService>();
  late ReceiptPaper _paper = _prefs.getReceiptPaper();
  late bool _bs = _prefs.getShowNepaliDate();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Receipt printer',
      subtitle: 'Paper size for receipts and the day closing slip',
      icon: Icons.print_outlined,
      iconColor: theme.colorScheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ReceiptPaper>(
            groupValue: _paper,
            onChanged: (v) {
              if (v == null) return;
              setState(() => _paper = v);
              _prefs.setReceiptPaper(v);
            },
            child: Column(
              children: [
                for (final paper in ReceiptPaper.values)
                  RadioListTile<ReceiptPaper>(
                    contentPadding: EdgeInsets.zero,
                    value: paper,
                    title: Text(paper.label),
                    subtitle: Text(paper.hint),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _bs,
            onChanged: (v) {
              setState(() => _bs = v);
              _prefs.setShowNepaliDate(v);
            },
            title: const Text('Show Nepali date (BS)'),
            subtitle: const Text('Miti on receipts, statements and reports'),
          ),
          const SizedBox(height: 4),
          Text(
            'Windows and Linux: install the printer\'s driver, then choose '
            'it when printing. Android: install the printer maker\'s print '
            'app (or RawBT for Bluetooth thermal printers) so it shows in '
            'the print screen.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Settings: load sample products and sales to show the app to a client.
class SampleDataCard extends StatefulWidget {
  const SampleDataCard({super.key});

  @override
  State<SampleDataCard> createState() => _SampleDataCardState();
}

class _SampleDataCardState extends State<SampleDataCard> {
  final _service = sl<SampleDataService>();
  bool _busy = false;
  bool? _canLoad;

  @override
  void initState() {
    super.initState();
    _service.canLoad().then((v) {
      if (mounted) setState(() => _canLoad = v);
    });
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      context.showSuccessSnackBar(done);
      AppRestarter.restart(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showErrorSnackBar(e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove sample data?'),
        content: const Text(
          'The 10 sample products and their sample sales are deleted. '
          'Products and sales you added yourself stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove sample data'),
          ),
        ],
      ),
    );
    if (ok == true) await _run(_service.remove, 'Sample data removed.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loaded = _service.isLoaded;
    if (!loaded && _canLoad != true) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: SectionCard(
        title: 'Sample shop',
        subtitle: loaded
            ? 'Sample products and sales are loaded'
            : 'Try AtlasIMS with example products and sales',
        icon: Icons.storefront_outlined,
        iconColor: theme.colorScheme.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loaded
                  ? 'Remove the sample data before you start selling for '
                      'real, so reports show only your shop.'
                  : 'Adds 10 products and a week of sales so every screen '
                      'has something to show. You can remove it later.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: loaded
                  ? OutlinedButton.icon(
                      onPressed: _busy ? null : _remove,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Remove sample data'),
                    )
                  : FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(_service.load, 'Sample shop loaded.'),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Load sample shop'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
