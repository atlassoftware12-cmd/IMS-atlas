import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:pdf/pdf.dart';

/// Paper the shop's receipt printer uses. Thermal printers take 58mm or
/// 80mm rolls; A4 is for ordinary office printers.
enum ReceiptPaper {
  mm58('58mm roll', 'Small thermal printers'),
  mm80('80mm roll', 'Standard thermal printers'),
  a4('A4 sheet', 'Office printers');

  const ReceiptPaper(this.label, this.hint);
  final String label;
  final String hint;

  static ReceiptPaper fromStorage(String? raw) => ReceiptPaper.values
      .firstWhere((e) => e.name == raw, orElse: () => ReceiptPaper.mm80);

  /// The chosen paper, read from this device's settings.
  static ReceiptPaper get current => sl.isRegistered<PreferencesService>()
      ? sl<PreferencesService>().getReceiptPaper()
      : ReceiptPaper.mm80;

  PdfPageFormat get pageFormat => switch (this) {
        // Printable width of a 58mm roll is about 48mm.
        mm58 => PdfPageFormat.roll57.copyWith(
            marginLeft: 3 * PdfPageFormat.mm,
            marginRight: 3 * PdfPageFormat.mm,
            marginTop: 4 * PdfPageFormat.mm,
            marginBottom: 6 * PdfPageFormat.mm,
          ),
        mm80 => PdfPageFormat.roll80.copyWith(
            marginLeft: 4 * PdfPageFormat.mm,
            marginRight: 4 * PdfPageFormat.mm,
            marginTop: 4 * PdfPageFormat.mm,
            marginBottom: 6 * PdfPageFormat.mm,
          ),
        // Keep a receipt-like column centred on the sheet.
        a4 => PdfPageFormat.a4.copyWith(
            marginLeft: 50 * PdfPageFormat.mm,
            marginRight: 50 * PdfPageFormat.mm,
            marginTop: 20 * PdfPageFormat.mm,
            marginBottom: 20 * PdfPageFormat.mm,
          ),
      };
}
