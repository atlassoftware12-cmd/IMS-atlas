import 'dart:typed_data';

import 'package:atlasims/core/utils/nepali_date.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/file_export_helper.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Builds, prints, and saves itemized POS sales invoice PDFs.
class InvoicePdfService {
  const InvoicePdfService();

  Future<Uint8List> buildInvoicePdfBytes({
    required SaleModel sale,
    required String storeName,
    String? storeAddress,
    String? storePhone,
    String currencySymbol = AppConstants.defaultCurrencySymbol,
    ReceiptPaper? paper,
  }) async {
    final doc = pw.Document(
      title: 'Invoice ${sale.invoiceNumber}',
      author: storeName,
    );

    final timestamp =
        DateTime.tryParse(sale.createdAt)?.formattedDateTime ?? sale.createdAt;

    doc.addPage(
      pw.Page(
        pageFormat: (paper ?? ReceiptPaper.current).pageFormat,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                storeName.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
              if (storeAddress != null && storeAddress.isNotEmpty)
                pw.Text(
                  storeAddress,
                  style: const pw.TextStyle(fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              if (storePhone != null && storePhone.isNotEmpty)
                pw.Text(
                  'Tel: $storePhone',
                  style: const pw.TextStyle(fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 0.6),
              pw.Text(
                'Invoice: ${sale.invoiceNumber}',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Date: $timestamp',
                style: const pw.TextStyle(fontSize: 8),
              ),
              if (NepaliDate.enabled && DateTime.tryParse(sale.createdAt) != null)
                pw.Text(
                  'Miti: ${NepaliDate.bs(DateTime.parse(sale.createdAt))}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              if (sale.customerName != null)
                pw.Text(
                  'Customer: ${sale.customerName}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              pw.Text(
                'Payment: ${sale.paymentMethod.label}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Divider(thickness: 0.6),
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 5,
                    child: pw.Text(
                      'Item',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Qty',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'Total',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              for (final item in sale.items)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        flex: 5,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              item.productName,
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                            pw.Text(
                              '@ ${MoneyUtils.format(item.unitPriceMinor, currencySymbol: currencySymbol)}',
                              style: const pw.TextStyle(
                                fontSize: 7,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          '${item.quantity}',
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          MoneyUtils.format(
                            item.lineTotalMinor,
                            currencySymbol: currencySymbol,
                          ),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                ),
              pw.Divider(thickness: 0.6),
              _summaryRow(
                'Subtotal (${sale.totalItems} items)',
                MoneyUtils.format(
                  sale.subtotalMinor,
                  currencySymbol: currencySymbol,
                ),
              ),
              if (sale.discountMinor > 0)
                _summaryRow(
                  'Discount',
                  '- ${MoneyUtils.format(sale.discountMinor, currencySymbol: currencySymbol)}',
                ),
              if (sale.taxMinor > 0)
                _summaryRow(
                  'Tax (${(sale.taxRateBps / 100).toStringAsFixed(2)}%)',
                  MoneyUtils.format(
                    sale.taxMinor,
                    currencySymbol: currencySymbol,
                  ),
                ),
              pw.SizedBox(height: 2),
              _summaryRow(
                'GRAND TOTAL',
                MoneyUtils.format(
                  sale.grandTotalMinor,
                  currencySymbol: currencySymbol,
                ),
                bold: true,
                fontSize: 9.5,
              ),
              _summaryRow(
                'Paid',
                MoneyUtils.format(
                  sale.paidMinor,
                  currencySymbol: currencySymbol,
                ),
              ),
              if (sale.changeMinor > 0)
                _summaryRow(
                  'Change',
                  MoneyUtils.format(
                    sale.changeMinor,
                    currencySymbol: currencySymbol,
                  ),
                ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Thank you for shopping with us!',
                style: const pw.TextStyle(fontSize: 8),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                'Powered by ${AppConstants.appName}',
                style: const pw.TextStyle(
                  fontSize: 7,
                  color: PdfColors.grey600,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  Future<void> printInvoice({
    required SaleModel sale,
    required String storeName,
    String? storeAddress,
    String? storePhone,
    String currencySymbol = AppConstants.defaultCurrencySymbol,
  }) async {
    final bytes = await buildInvoicePdfBytes(
      sale: sale,
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      currencySymbol: currencySymbol,
    );
    await Printing.layoutPdf(
      name: '${sale.invoiceNumber}.pdf',
      format: ReceiptPaper.current.pageFormat,
      onLayout: (_) async => bytes,
    );
  }

  Future<String> saveInvoicePdf({
    required SaleModel sale,
    required String storeName,
    String? storeAddress,
    String? storePhone,
    String currencySymbol = AppConstants.defaultCurrencySymbol,
  }) async {
    final bytes = await buildInvoicePdfBytes(
      sale: sale,
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      currencySymbol: currencySymbol,
    );
    final safeInvoice =
        sale.invoiceNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return saveBinaryFile(
      bytes: bytes,
      filename: 'invoice_$safeInvoice.pdf',
      mimeType: 'application/pdf',
    );
  }

  static pw.Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    double fontSize = 8,
  }) {
    final style = pw.TextStyle(
      fontSize: fontSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}
