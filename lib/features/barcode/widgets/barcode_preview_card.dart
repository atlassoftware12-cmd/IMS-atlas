import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/material.dart';

/// Displays a live scannable barcode label preview matching Section 6 format:
/// Store header, barcode bars on white quiet-zone, Product, Price, Barcode.
class BarcodePreviewCard extends StatelessWidget {
  const BarcodePreviewCard({
    super.key,
    required this.label,
    required this.onQuantityChanged,
    required this.onPrint,
    required this.onSavePdf,
    required this.onSaveImage,
    this.isBusy = false,
  });

  final BarcodeLabelData label;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onPrint;
  final VoidCallback onSavePdf;
  final VoidCallback onSaveImage;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final symbology = label.format == BarcodeFormatType.ean13 &&
            BarcodeUtils.isValidEan13(label.barcodeValue)
        ? bc.Barcode.ean13()
        : bc.Barcode.code128();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Label Preview (${label.format.label})',
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                Chip(label: Text('${label.quantity} label(s)')),
              ],
            ),
            const SizedBox(height: 12),
            // High-contrast white label card so camera scanners read directly off screen too.
            Center(
              child: Container(
                width: 320,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label.storeName.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 1.1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 260,
                      height: 82,
                      child: CustomPaint(
                        painter: _BarcodePainter(
                          symbology: symbology,
                          data: label.barcodeValue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Product: ${label.productName}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Price: ${label.priceText}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Barcode: ${label.barcodeValue}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Print Quantity:'),
                const Spacer(),
                IconButton.outlined(
                  onPressed: isBusy || label.quantity <= 1
                      ? null
                      : () => onQuantityChanged(label.quantity - 1),
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    '${label.quantity}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton.outlined(
                  onPressed: isBusy
                      ? null
                      : () => onQuantityChanged(label.quantity + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: isBusy ? null : onPrint,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Print Labels'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onSavePdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Save PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onSaveImage,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Save PNG'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({
    required this.symbology,
    required this.data,
  });

  final bc.Barcode symbology;
  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final elements = symbology.make(
      data,
      width: size.width,
      height: size.height,
      drawText: false,
    );

    final paint = Paint()..color = Colors.black;
    for (final element in elements) {
      if (element is bc.BarcodeBar && element.black) {
        canvas.drawRect(
          Rect.fromLTWH(
            element.left,
            element.top,
            element.width,
            element.height,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.symbology != symbology;
  }
}
