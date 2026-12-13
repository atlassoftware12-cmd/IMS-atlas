/// Utilities for validating and generating scannable retail barcodes.
abstract final class BarcodeUtils {
  /// Computes the GS1 check digit for a 12-digit EAN-13 payload.
  ///
  /// Throws [ArgumentError] if [first12Digits] is not exactly 12 ASCII digits.
  static int computeEan13CheckDigit(String first12Digits) {
    if (!RegExp(r'^\d{12}$').hasMatch(first12Digits)) {
      throw ArgumentError.value(
        first12Digits,
        'first12Digits',
        'EAN-13 payload must contain exactly 12 numeric digits.',
      );
    }

    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = first12Digits.codeUnitAt(i) - 48;
      sum += i.isEven ? digit : digit * 3;
    }
    return (10 - (sum % 10)) % 10;
  }

  /// Builds a valid 13-digit EAN-13 string from a 12-digit prefix.
  static String buildEan13(String first12Digits) {
    final checkDigit = computeEan13CheckDigit(first12Digits);
    return '$first12Digits$checkDigit';
  }

  /// Validates whether [barcode] is a valid 13-digit EAN-13 with matching check digit.
  static bool isValidEan13(String barcode) {
    if (!RegExp(r'^\d{13}$').hasMatch(barcode)) return false;
    final expected = computeEan13CheckDigit(barcode.substring(0, 12));
    final actual = barcode.codeUnitAt(12) - 48;
    return expected == actual;
  }

  /// Validates Code 128 printable ASCII payload (non-empty, up to 48 chars).
  static bool isValidCode128(String barcode) {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty || trimmed.length > 48) return false;
    return trimmed.codeUnits.every((c) => c >= 32 && c <= 126);
  }

  /// Generates an auto SKU when the user omits one.
  static String generateSku({String prefix = 'ATL', int? sequence}) {
    final stamp = sequence ?? DateTime.now().millisecondsSinceEpoch % 100000000;
    return '$prefix-${stamp.toString().padLeft(6, '0')}';
  }
}
