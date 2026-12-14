import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/barcode_scanner_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// The single POS input: a USB/Bluetooth scanner types into it and presses
/// Enter, a cashier types to search, and on phones the camera can feed it.
/// It keeps focus after every submit so consecutive scans are never lost.
class PosScannerPanel extends StatefulWidget {
  const PosScannerPanel({
    super.key,
    required this.isCameraActive,
    required this.onToggleCamera,
    required this.onBarcodeDetected,
    this.onQueryChanged,
    this.onSubmitted,
  });

  final bool isCameraActive;
  final VoidCallback onToggleCamera;
  final void Function(String barcode, {required bool fromCamera})
  onBarcodeDetected;

  /// Called on every keystroke for live product search.
  final ValueChanged<String>? onQueryChanged;

  /// Called on Enter. When null, the text is treated as a barcode.
  final ValueChanged<String>? onSubmitted;

  @override
  State<PosScannerPanel> createState() => _PosScannerPanelState();
}

class _PosScannerPanelState extends State<PosScannerPanel>
    with WidgetsBindingObserver {
  final _barcodeController = TextEditingController();
  final _barcodeFocusNode = FocusNode();
  MobileScannerController? _controller;

  bool get _supportsCamera => cameraScanningSupported;

  bool get _isDesktop =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  /// False while another tab is showing: tabs stay alive in the
  /// background, and a hidden POS camera would block scanning elsewhere.
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible != _visible) {
      _visible = visible;
      _syncController();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    // Ignore the "Allow camera?" popup (it makes the app inactive too):
    // stopping during the first start leaves the camera "busy".
    if (c == null || !c.value.hasCameraPermission) return;
    switch (state) {
      case AppLifecycleState.resumed:
        c.start().catchError((Object _) {});
      case AppLifecycleState.inactive:
        c.stop().catchError((Object _) {});
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  @override
  void didUpdateWidget(covariant PosScannerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCameraActive != widget.isCameraActive) {
      _syncController();
    }
  }

  bool get _wantCamera => widget.isCameraActive && _supportsCamera && _visible;

  /// The camera being released; a new one waits for it.
  Future<void> _closing = Future<void>.value();
  bool _opening = false;

  /// Creates the camera only while it's wanted and disposes it otherwise,
  /// so the device camera is free whenever this preview isn't on screen.
  void _syncController() {
    if (_wantCamera && _controller == null && !_opening) {
      _opening = true;
      // Opening a camera while the previous one is still closing is what
      // Android reports as "camera busy".
      _closing.whenComplete(() {
        _opening = false;
        if (!mounted || !_wantCamera || _controller != null) return;
        setState(() {
          _controller = MobileScannerController(
            formats: kRetailBarcodeFormats,
            cameraResolution: kScannerResolution,
            detectionSpeed: DetectionSpeed.normal,
          );
        });
      });
    } else if (!_wantCamera && _controller != null) {
      _release();
    }
  }

  void _release() {
    final c = _controller;
    _controller = null;
    if (c != null) {
      _closing = c
          .dispose()
          .catchError((Object _) {})
          .then((_) => Future<void>.delayed(const Duration(milliseconds: 300)));
    }
  }

  void _restartCamera() {
    setState(_release);
    _syncController();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _barcodeController.dispose();
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  void _submitManualBarcode() {
    final code = _barcodeController.text.trim();
    if (code.isEmpty) return;
    if (widget.onSubmitted != null) {
      widget.onSubmitted!(code);
    } else {
      widget.onBarcodeDetected(code, fromCamera: false);
    }
    _barcodeController.clear();
    widget.onQueryChanged?.call('');
    setState(() {});
    // Keep focus so the next USB/Bluetooth scanner read lands here too.
    _barcodeFocusNode.requestFocus();
  }

  void _clear() {
    _barcodeController.clear();
    widget.onQueryChanged?.call('');
    setState(() {});
    _barcodeFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final hasText = _barcodeController.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _barcodeController,
          focusNode: _barcodeFocusNode,
          autofocus: _isDesktop,
          textInputAction: TextInputAction.done,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: 'Scan a barcode or search products',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: 14,
            ),
            prefixIcon: const Icon(Icons.barcode_reader, size: 20),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasText)
                  IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: _clear,
                  ),
                if (widget.isCameraActive && _controller != null)
                  IconButton(
                    tooltip: 'Toggle flash',
                    icon: const Icon(Icons.flash_on_outlined, size: 18),
                    onPressed: () => _controller?.toggleTorch(),
                  ),
                IconButton(
                  tooltip: widget.isCameraActive
                      ? 'Close camera'
                      : 'Scan with camera',
                  isSelected: widget.isCameraActive,
                  icon: const Icon(Icons.photo_camera_outlined, size: 19),
                  selectedIcon: Icon(
                    Icons.photo_camera_rounded,
                    size: 19,
                    color: palette.textPrimary,
                  ),
                  onPressed: widget.onToggleCamera,
                ),
                const SizedBox(width: AppSpace.xs),
              ],
            ),
          ),
          onChanged: (value) {
            setState(() {});
            widget.onQueryChanged?.call(value);
          },
          onSubmitted: (_) => _submitManualBarcode(),
        ),
        if (widget.isCameraActive) ...[
          const SizedBox(height: AppSpace.sm),
          ClipRRect(
            borderRadius: BorderRadius.zero,
            child: SizedBox(
              height: MediaQuery.sizeOf(context).width < 600 ? 150 : 200,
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
                      errorBuilder: (context, error, child) => ScannerErrorView(
                        error: error,
                        onRetry: _restartCamera,
                      ),
                    )
                  : const _CameraNote(
                      text:
                          'Camera scanning works on phones and Macs. '
                          'Use a USB scanner or type the code above.',
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CameraNote extends StatelessWidget {
  const _CameraNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.subtle,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
