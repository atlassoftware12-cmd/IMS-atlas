import 'package:atlasims/core/utils/validators.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Supported retail product barcode formats (QR-independent by default).
const List<BarcodeFormat> kRetailBarcodeFormats = [
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.code93,
  BarcodeFormat.itf,
  BarcodeFormat.codabar,
];

/// Camera feed size requested for scanning. Android otherwise defaults to
/// 480x640, too low for thin retail barcodes on budget phones; devices that
/// can't do 1080p fall back to their closest size.
const Size kScannerResolution = Size(1920, 1080);

/// Opens a modal bottom sheet to scan a single product barcode via camera
/// or enter it manually as fallback.
Future<String?> showSingleBarcodeScannerSheet(
  BuildContext context, {
  String title = 'Scan Product Barcode',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SingleBarcodeScannerSheet(title: title),
  );
}

class _SingleBarcodeScannerSheet extends StatefulWidget {
  const _SingleBarcodeScannerSheet({required this.title});

  final String title;

  @override
  State<_SingleBarcodeScannerSheet> createState() =>
      _SingleBarcodeScannerSheetState();
}

class _SingleBarcodeScannerSheetState
    extends State<_SingleBarcodeScannerSheet> {
  final _manualController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  MobileScannerController? _scannerController;
  bool _handled = false;

  bool get _supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  void initState() {
    super.initState();
    if (_supportsCamera) {
      _scannerController = MobileScannerController(
        formats: kRetailBarcodeFormats,
        cameraResolution: kScannerResolution,
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _submitBarcode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || _handled) return;
    _handled = true;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (_scannerController != null)
                IconButton(
                  icon: const Icon(Icons.flash_on_outlined),
                  tooltip: 'Toggle flash',
                  onPressed: () => _scannerController?.toggleTorch(),
                ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_scannerController != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.zero,
              child: SizedBox(
                height: 240,
                child: MobileScanner(
                  controller: _scannerController!,
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final value = barcode.rawValue;
                      if (value != null && value.trim().isNotEmpty) {
                        _submitBarcode(value);
                        break;
                      }
                    }
                  },
                  errorBuilder: (context, error, child) {
                    return ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Camera unavailable (${error.errorCode.name}). Enter barcode manually below.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
          ] else
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.zero,
              ),
              child: const Text(
                'Camera scanning is available on mobile devices. Enter or paste a barcode below (or use a USB barcode wedge scanner).',
              ),
            ),
          Form(
            key: _formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _manualController,
                    autofocus: !_supportsCamera,
                    decoration: const InputDecoration(
                      labelText: 'Barcode Value',
                      hintText: 'e.g. 8901234567890',
                    ),
                    validator: (v) =>
                        Validators.requiredField(v, fieldName: 'Barcode'),
                    onFieldSubmitted: (value) {
                      if (_formKey.currentState?.validate() ?? false) {
                        _submitBarcode(value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      _submitBarcode(_manualController.text);
                    }
                  },
                  child: const Text('Use'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
