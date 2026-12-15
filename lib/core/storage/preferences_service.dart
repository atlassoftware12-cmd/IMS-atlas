import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/printing/receipt_paper.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keys used in [SharedPreferences] for fast app-level configuration.
abstract final class PreferenceKeys {
  static const String themeMode = 'theme_mode';
  static const String storeName = 'store_name';
  static const String currencySymbol = 'currency_symbol';
  static const String taxRateBps = 'tax_rate_bps';
  static const String allowOverStockSales = 'allow_over_stock_sales';
  static const String barcodePrefix = 'barcode_prefix';
  static const String receiptPaper = 'receipt_paper';
  static const String lastBackupAt = 'last_backup_at';
  static const String sampleDataLoaded = 'sample_data_loaded';
  static const String showNepaliDate = 'show_nepali_date';
  static const String supportPhone = 'support_phone';
}

/// Wrapper over [SharedPreferences] for synchronous reads and safe writes.
class PreferencesService {
  const PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode getThemeMode() {
    final value = _prefs.getString(PreferenceKeys.themeMode);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<bool> setThemeMode(ThemeMode mode) {
    return _prefs.setString(PreferenceKeys.themeMode, mode.name);
  }

  String getStoreName() =>
      _prefs.getString(PreferenceKeys.storeName) ?? AppConstants.defaultStoreName;

  Future<bool> setStoreName(String name) =>
      _prefs.setString(PreferenceKeys.storeName, name.trim());

  String getCurrencySymbol() =>
      _prefs.getString(PreferenceKeys.currencySymbol) ??
      AppConstants.defaultCurrencySymbol;

  Future<bool> setCurrencySymbol(String symbol) =>
      _prefs.setString(PreferenceKeys.currencySymbol, symbol.trim());

  int getTaxRateBps() =>
      _prefs.getInt(PreferenceKeys.taxRateBps) ?? AppConstants.defaultTaxRateBps;

  Future<bool> setTaxRateBps(int bps) =>
      _prefs.setInt(PreferenceKeys.taxRateBps, bps);

  bool getAllowOverStockSales() =>
      _prefs.getBool(PreferenceKeys.allowOverStockSales) ?? false;

  Future<bool> setAllowOverStockSales(bool allow) =>
      _prefs.setBool(PreferenceKeys.allowOverStockSales, allow);

  String getBarcodePrefix() =>
      _prefs.getString(PreferenceKeys.barcodePrefix) ?? '200';

  Future<bool> setBarcodePrefix(String prefix) =>
      _prefs.setString(PreferenceKeys.barcodePrefix, prefix.trim());

  ReceiptPaper getReceiptPaper() =>
      ReceiptPaper.fromStorage(_prefs.getString(PreferenceKeys.receiptPaper));

  Future<bool> setReceiptPaper(ReceiptPaper paper) =>
      _prefs.setString(PreferenceKeys.receiptPaper, paper.name);

  /// When this device last saved a backup file, or null if never.
  DateTime? getLastBackupAt() =>
      DateTime.tryParse(_prefs.getString(PreferenceKeys.lastBackupAt) ?? '');

  Future<bool> setLastBackupAt(DateTime at) =>
      _prefs.setString(PreferenceKeys.lastBackupAt, at.toIso8601String());

  bool getSampleDataLoaded() =>
      _prefs.getBool(PreferenceKeys.sampleDataLoaded) ?? false;

  Future<bool> setSampleDataLoaded(bool loaded) =>
      _prefs.setBool(PreferenceKeys.sampleDataLoaded, loaded);

  /// Show Bikram Sambat dates on receipts and reports. On by default.
  bool getShowNepaliDate() =>
      _prefs.getBool(PreferenceKeys.showNepaliDate) ?? true;

  Future<bool> setShowNepaliDate(bool show) =>
      _prefs.setBool(PreferenceKeys.showNepaliDate, show);
}
