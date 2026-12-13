import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/core/utils/money_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyUtils', () {
    test('converts and formats minor units accurately without float drift', () {
      expect(MoneyUtils.toMinorUnits(100.50), 10050);
      expect(MoneyUtils.tryParseToMinorUnits('1,250.75'), 125075);
      expect(MoneyUtils.format(10000), 'Rs. 100');
      expect(MoneyUtils.format(10050, forceDecimals: true), 'Rs. 100.50');
      expect(MoneyUtils.format(24960), 'Rs. 249.60');
      expect(MoneyUtils.format(-24960), 'Rs. -249.60');
      expect(MoneyUtils.calculateTaxFromBps(10000, 1300), 1300);
    });
  });

  group('BarcodeUtils', () {
    test('computes and validates EAN-13 check digit', () {
      final code = BarcodeUtils.buildEan13('200000000001');
      expect(code.length, 13);
      expect(BarcodeUtils.isValidEan13(code), isTrue);
      expect(BarcodeUtils.isValidEan13('1000000000012'), isFalse);
    });

    test('validates Code 128 printable ASCII payloads', () {
      expect(BarcodeUtils.isValidCode128('ATL-000123'), isTrue);
      expect(BarcodeUtils.isValidCode128('   '), isFalse);
    });
  });
}
