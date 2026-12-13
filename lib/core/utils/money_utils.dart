import 'package:atlasims/core/utils/app_constants.dart';
import 'package:intl/intl.dart';

/// Precision-safe monetary arithmetic using integer minor units (e.g., paisa).
///
/// 100 minor units equal 1.00 major currency unit (e.g., Rs. 1.00 = 100 paisa).
abstract final class MoneyUtils {
  static const int minorUnitsPerMajor = 100;

  static final NumberFormat _wholeFormat = NumberFormat('#,##0');
  static final NumberFormat _fixedFormat = NumberFormat('#,##0.00');

  /// Converts a major-unit double (e.g., 100.50) to integer minor units (10050).
  static int toMinorUnits(double amount) {
    return (amount * minorUnitsPerMajor).round();
  }

  /// Parses a user-entered string (e.g., "100.50") to integer minor units.
  static int? tryParseToMinorUnits(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return toMinorUnits(parsed);
  }

  /// Converts integer minor units back to a major-unit double for input display.
  static double toMajorUnits(int minorUnits) {
    return minorUnits / minorUnitsPerMajor;
  }

  /// Formats integer minor units with currency prefix, e.g., `Rs. 100` or `Rs. 100.5`.
  static String format(
    int minorUnits, {
    String currencySymbol = AppConstants.defaultCurrencySymbol,
    bool forceDecimals = false,
  }) {
    final value = toMajorUnits(minorUnits);
    // Whole amounts stay clean ("Rs. 100"); any paisa always shows two
    // digits ("Rs. 249.60", never "Rs. 249.6").
    final hasPaisa = minorUnits % minorUnitsPerMajor != 0;
    final formatted = (forceDecimals || hasPaisa)
        ? _fixedFormat.format(value)
        : _wholeFormat.format(value);
    return currencySymbol.isEmpty ? formatted : '$currencySymbol $formatted';
  }

  /// Computes `unitPriceMinor * quantity`.
  static int lineTotal(int unitPriceMinor, int quantity) {
    return unitPriceMinor * quantity;
  }

  /// Computes tax in minor units using basis points (e.g., 1300 bps = 13%).
  static int calculateTaxFromBps(int taxableMinor, int taxRateBps) {
    if (taxableMinor <= 0 || taxRateBps <= 0) return 0;
    return ((taxableMinor * taxRateBps) / 10000).round();
  }
}
