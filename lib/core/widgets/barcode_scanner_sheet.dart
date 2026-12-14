import 'package:atlasims/core/utils/validators.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// ignore: implementation_imports
import 'package:mobile_scanner/src/method_channel/mobile_scanner_method_channel.dart';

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

/// Camera scanning works in the Android, iPhone and Mac apps and in the
/// browser version (the browser asks for camera permission). Windows and
/// Linux have no camera support in the scanner library: type or use a USB
/// scanner there.
bool get cameraScanningSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;

/// Camera feed size requested for scanning. Android otherwise defaults to
/// 480x640, too low for thin retail barcodes on budget phones; devices that
/// can't do 1080p fall back to their closest size.
const Size kScannerResolution = Size(1920, 1080);

/// Frees the phone camera even if a previous scanner never finished
/// stopping. On Android every scanner in the app shares one camera: if a
/// scanner is closed while its camera is still starting, the library
/// skips the stop and the next scanner fails with "already started".
Future<void> releaseScannerCamera() async {
  final platform = MobileScannerPlatform.instance;
  if (platform is MethodChannelMobileScanner) {
    try {
      await platform.stop(force: true);
    } on Object {
      // Nothing was running.
    }
  }
}

/// One camera start at a time across the whole app.
Future<void> _cameraQueue = Future<void>.value();

/// Starts [controller] safely: frees the camera first, and if it still
/// fails to open, frees it again and retries once before showing an error.
Future<void> startScannerCamera(
  MobileScannerController controller, {
  bool Function()? stillWanted,
}) {
  final run = _cameraQueue.then((_) async {
    bool wanted() => stillWanted?.call() ?? true;
    for (var attempt = 0; attempt < 2; attempt++) {
      if (!wanted() || controller.value.isRunning) return;
      await releaseScannerCamera();
      if (attempt > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!wanted()) return;
      }
      try {
        await controller.start();
      } on MobileScannerException {
        return; // Disposed meanwhile.
      }
      final code = controller.value.error?.errorCode;
      if (code != MobileScannerErrorCode.controllerAlreadyInitialized &&
          code != MobileScannerErrorCode.genericError) {
        return;
      }
    }
  });
  _cameraQueue = run.catchError((Object _) {});
  return _cameraQueue;
}

/// Stops and disposes [controller] and makes sure the camera is free.
Future<void> closeScannerCamera(MobileScannerController controller) {
  final run = _cameraQueue.then((_) async {
    try {
      await controller.stop();
    } on Object {
      // Already stopped or disposed.
    }
    await controller.dispose().catchError((Object _) {});
    await releaseScannerCamera();
  });
  _cameraQueue = run.catchError((Object _) {});
  return _cameraQueue;
}

/// Plain-language reason the camera couldn't start, with what to do next.
String cameraErrorMessage(MobileScannerException error) {
  return switch (error.errorCode) {
    MobileScannerErrorCode.permissionDenied =>
      'Camera access is off. Allow the camera for AtlasIMS in your '
          "device's Settings, then tap Try again.",
    MobileScannerErrorCode.unsupported =>
      'No camera found on this device. Type the barcode or use a USB '
          'scanner.',
    _ =>
      "The camera didn't start. Tap Try again. If it keeps happening, "
          'close AtlasIMS fully and open it again.',
  };
}

/// Shown in place of the camera preview when it fails, with a retry.
class ScannerErrorView extends StatelessWidget {
  const ScannerErrorView({super.key, required this.error, this.onRetry});

  final MobileScannerException error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                cameraErrorMessage(error),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              // Small code for support: tells us which step failed.
              Text(
                [
                  error.errorCode.name,
                  if (error.errorDetails?.code case final c?) c,
                  if (error.errorDetails?.message case final m?) m,
                ].join(' · '),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (onRetry != null &&
                  error.errorCode != MobileScannerErrorCode.unsupported) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Try again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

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

class _SingleBarcodeScannerSheetState extends State<_SingleBarcodeScannerSheet>
    with WidgetsBindingObserver {
  final _manualController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  MobileScannerController? _scannerController;
  bool _handled = false;

  bool get _supportsCamera => cameraScanningSupported;

  @override
  void initState() {
    super.initState();
    if (_supportsCamera) {
      _scannerController = MobileScannerController(
        formats: kRetailBarcodeFormats,
        cameraResolution: kScannerResolution,
        detectionSpeed: DetectionSpeed.noDuplicates,
        // Started by startScannerCamera, which frees the camera first.
        autoStart: false,
      );
      WidgetsBinding.instance.addObserver(this);
      startScannerCamera(_scannerController!, stillWanted: () => mounted);
    }
  }

  // Release the camera while the app is in the background (calls, app
  // switching, screen lock) and take it back on return; otherwise Android
  // keeps it and the scanner fails with a generic error.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _scannerController;
    // While Android's "Allow camera?" popup is up the app is inactive too;
    // stopping then would cancel the first start and leave the camera
    // "busy". The library's own example skips until permission is granted.
    if (c == null || !c.value.hasCameraPermission) return;
    switch (state) {
      case AppLifecycleState.resumed:
        startScannerCamera(c, stillWanted: () => mounted);
      case AppLifecycleState.inactive:
        c.stop().catchError((Object _) {});
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  /// Stops fully, waits for the camera to be released, then starts again.
  Future<void> _restartScanner() async {
    final c = _scannerController;
    if (c == null) return;
    await c.stop().catchError((Object _) {});
    await releaseScannerCamera();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    await startScannerCamera(c, stillWanted: () => mounted);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _scannerController;
    if (c != null) closeScannerCamera(c);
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
                  errorBuilder: (context, error, child) =>
                      ScannerErrorView(error: error, onRetry: _restartScanner),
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
                'This device has no camera for scanning. Type or paste the '
                'barcode below, or use a USB barcode scanner.',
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
