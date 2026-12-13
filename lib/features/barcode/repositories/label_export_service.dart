import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/core/utils/file_export_helper.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/material.dart' as material;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Generates vector barcode label PDFs, printable jobs, and PNG label images.
class LabelExportService {
  const LabelExportService();

  /// Resolves the appropriate [bc.Barcode] symbology for [data].
  bc.Barcode resolveSymbology(BarcodeLabelData data) {
    if (data.format == BarcodeFormatType.ean13 &&
        BarcodeUtils.isValidEan13(data.barcodeValue)) {
      return bc.Barcode.ean13();
    }
    return bc.Barcode.code128();
  }

  /// Builds a multi-label A4 PDF repeating the product label [data.quantity] times.
  Future<Uint8List> buildLabelsPdfBytes(BarcodeLabelData data) async {
    final doc = pw.Document(
      title: '${data.productName} Barcode Labels',
      author: data.storeName,
    );

    final count = data.quantity.clamp(1, 500);
    final symbology = resolveSymbology(data);

    // 3 columns x 8 rows = 24 labels per A4 page.
    const labelsPerPage = 24;
    final totalPages = (count / labelsPerPage).ceil();

    for (var pageIndex = 0; pageIndex < totalPages; pageIndex++) {
      final start = pageIndex * labelsPerPage;
      final end = (start + labelsPerPage).clamp(0, count);
      final pageCount = end - start;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(18),
          build: (context) {
            return pw.GridView(
              crossAxisCount: 3,
              childAspectRatio: 1.55,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                for (var i = 0; i < pageCount; i++)
                  pw.Container(
                    padding: const pw.EdgeInsets.all(6),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: PdfColors.grey400,
                        width: 0.6,
                      ),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          data.storeName.toUpperCase(),
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                          maxLines: 1,
                        ),
                        pw.BarcodeWidget(
                          barcode: symbology,
                          data: data.barcodeValue,
                          width: 120,
                          height: 40,
                          drawText: false,
                        ),
                        pw.Column(
                          children: [
                            pw.Text(
                              'Product: ${data.productName}',
                              style: const pw.TextStyle(fontSize: 7.5),
                              maxLines: 1,
                              textAlign: pw.TextAlign.center,
                            ),
                            pw.Text(
                              'Price: ${data.priceText}',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                              ),
                              maxLines: 1,
                            ),
                            pw.Text(
                              'Barcode: ${data.barcodeValue}',
                              style: const pw.TextStyle(fontSize: 6.5),
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }

  /// Renders a crisp single label PNG image suitable for sharing or thermal printers.
  Future<Uint8List> buildLabelPngBytes(BarcodeLabelData data) async {
    const width = 600.0;
    const height = 340.0;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      const ui.Rect.fromLTWH(0, 0, width, height),
    );

    // White background for reliable camera scanning.
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, width, height),
      ui.Paint()..color = material.Colors.white,
    );

    // Store header
    _drawCenteredText(
      canvas,
      text: data.storeName.toUpperCase(),
      y: 18,
      maxWidth: width - 40,
      style: const material.TextStyle(
        color: material.Colors.black,
        fontSize: 22,
        fontWeight: material.FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );

    // Barcode bars
    final symbology = resolveSymbology(data);
    final elements = symbology.make(
      data.barcodeValue,
      width: 480,
      height: 150,
      drawText: false,
    );
    const offsetX = (width - 480) / 2;
    const offsetY = 58.0;
    final barPaint = ui.Paint()..color = material.Colors.black;

    for (final elem in elements) {
      if (elem is bc.BarcodeBar && elem.black) {
        canvas.drawRect(
          ui.Rect.fromLTWH(
            offsetX + elem.left,
            offsetY + elem.top,
            elem.width,
            elem.height,
          ),
          barPaint,
        );
      }
    }

    _drawCenteredText(
      canvas,
      text: 'Product: ${data.productName}',
      y: 222,
      maxWidth: width - 40,
      style: const material.TextStyle(
        color: material.Colors.black,
        fontSize: 20,
        fontWeight: material.FontWeight.w600,
      ),
    );

    _drawCenteredText(
      canvas,
      text: 'Price: ${data.priceText}',
      y: 254,
      maxWidth: width - 40,
      style: const material.TextStyle(
        color: material.Colors.black,
        fontSize: 20,
        fontWeight: material.FontWeight.bold,
      ),
    );

    _drawCenteredText(
      canvas,
      text: 'Barcode: ${data.barcodeValue}',
      y: 288,
      maxWidth: width - 40,
      style: const material.TextStyle(
        color: material.Colors.black87,
        fontSize: 16,
      ),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Opens the native print dialog with the generated multi-label PDF.
  Future<void> printLabels(BarcodeLabelData data) async {
    final bytes = await buildLabelsPdfBytes(data);
    await Printing.layoutPdf(
      name: '${data.productName}_labels.pdf',
      onLayout: (_) async => bytes,
    );
  }

  /// Saves the PDF file to documents (or downloads on Web) and returns status/path.
  Future<String> savePdfFile(BarcodeLabelData data) async {
    final bytes = await buildLabelsPdfBytes(data);
    final safeName = data.barcodeValue.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return saveBinaryFile(
      bytes: bytes,
      filename: 'barcode_$safeName.pdf',
      mimeType: 'application/pdf',
    );
  }

  /// Saves the PNG label image to documents (or downloads on Web) and returns status/path.
  Future<String> saveImageFile(BarcodeLabelData data) async {
    final bytes = await buildLabelPngBytes(data);
    final safeName = data.barcodeValue.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return saveBinaryFile(
      bytes: bytes,
      filename: 'barcode_$safeName.png',
      mimeType: 'image/png',
    );
  }

  static void _drawCenteredText(
    ui.Canvas canvas, {
    required String text,
    required double y,
    required double maxWidth,
    required material.TextStyle style,
  }) {
    final painter = material.TextPainter(
      text: material.TextSpan(text: text, style: style),
      textDirection: material.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: maxWidth);

    final dx = (600.0 - painter.width) / 2;
    painter.paint(canvas, ui.Offset(dx, y));
  }
}
