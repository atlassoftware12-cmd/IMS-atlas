import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Continuous barcode scanner panel for POS billing (supports camera & manual/USB wedge).
class PosScannerPanel extends StatefulWidget {
  const PosScannerPanel({
    super.key,
    required this.isCameraActive,
    required this.onToggleCamera,
    required this.onBarcodeDetected,
  });

  final bool isCameraActive;
  final VoidCallback onToggleCamera;
  final void Function(String barcode, {required bool fromCamera})
      onBarcodeDetected;

  @override
  State<PosScannerPanel> createState() => _PosScannerPanelState();
}

class _PosScannerPanelState extends State<PosScannerPanel> {
  final _barcodeController = TextEditingController();
  final _barcodeFocusNode = FocusNode();
  MobileScannerController? _controller;

  bool get _supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant PosScannerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCameraActive != widget.isCameraActive) {
      _syncController();
    }
  }

  void _syncController() {
    if (widget.isCameraActive && _supportsCamera && _controller == null) {
      _controller = MobileScannerController(
        formats: kRetailBarcodeFormats,
        detectionSpeed: DetectionSpeed.normal,
      );
    } else if (!widget.isCameraActive && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _barcodeController.dispose();
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  void _submitManualBarcode() {
    final code = _barcodeController.text.trim();
    if (code.isEmpty) return;
    widget.onBarcodeDetected(code, fromCamera: false);
    _barcodeController.clear();
    // Keep focus so the next USB/Bluetooth scanner read lands here too.
    _barcodeFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Barcode Scanner',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (widget.isCameraActive && _controller != null)
                  IconButton(
                    tooltip: 'Toggle flash',
                    icon: const Icon(Icons.flash_on_outlined),
                    onPressed: () => _controller?.toggleTorch(),
                  ),
                FilledButton.tonalIcon(
                  onPressed: widget.onToggleCamera,
                  icon: Icon(
                    widget.isCameraActive
                        ? Icons.videocam_off_outlined
                        : Icons.videocam_outlined,
                  ),
                  label: Text(widget.isCameraActive ? 'Hide Cam' : 'Open Cam'),
                ),
              ],
            ),
            if (widget.isCameraActive) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).width < 600 ? 150 : 190,
                  child: _controller != null
                      ? MobileScanner(
                          controller: _controller!,
                          onDetect: (capture) {
                            for (final barcode in capture.barcodes) {
                              final raw = barcode.rawValue;
                              if (raw != null && raw.trim().isNotEmpty) {
                                widget.onBarcodeDetected(
                                  raw.trim(),
                                  fromCamera: true,
                                );
                                break;
                              }
                            }
                          },
                          errorBuilder: (context, error, child) {
                            return ColoredBox(
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: Center(
                                child: Text(
                                  'Camera error: ${error.errorCode.name}',
                                ),
                              ),
                            );
                          },
                        )
                      : ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'Live camera scanning is active on mobile devices. Use the barcode input below or a USB scanner.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _barcodeController,
                    focusNode: _barcodeFocusNode,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Scan or enter exact barcode...',
                      prefixIcon: Icon(Icons.barcode_reader),
                    ),
                    onSubmitted: (_) => _submitManualBarcode(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _submitManualBarcode,
                  child: const Text('Add'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
