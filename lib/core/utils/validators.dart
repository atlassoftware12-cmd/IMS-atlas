import 'package:atlasims/core/utils/money_utils.dart';

/// Shared form field validators across AtlasIMS modules.
abstract final class Validators {
  static String? requiredField(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? nonNegativePrice(String? value, {String fieldName = 'Price'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final minor = MoneyUtils.tryParseToMinorUnits(value);
    if (minor == null || minor < 0) {
      return 'Enter a valid non-negative $fieldName';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String fieldName = 'Quantity'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative integer for $fieldName';
    }
    return null;
  }

  static String? positiveInt(String? value, {String fieldName = 'Quantity'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return '$fieldName must be greater than zero';
    }
    return null;
  }
}
