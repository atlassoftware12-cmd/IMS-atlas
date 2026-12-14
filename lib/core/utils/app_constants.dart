/// Application-wide constants for AtlasIMS.
abstract final class AppConstants {
  static const String appName = 'AtlasIMS';
  static const String appFullName = 'Atlas Inventory Management System';
  static const String developerName = 'Atlas Software Nepal';

  /// Keep in step with `version:` in pubspec.yaml. The licence server's
  /// LATEST_VERSION is compared with this to offer updates.
  static const String appVersion = '1.1.1';

  /// AtlasIMS licence server (Cloudflare Worker in /server).
  /// Release files for in-app updates (the server can override this).
  static const String downloadBase =
      'https://github.com/atlassoftware12-cmd/IMS-atlas/releases/latest/download/';

  static const String licenceServerUrl =
      'https://atlasims-api.atlassoftware12.workers.dev';
  static const String defaultStoreName = 'ATLAS STORE';
  static const String defaultCurrencySymbol = 'Rs.';
  static const String databaseName = 'atlasims.db';
  static const int databaseVersion = 2;

  /// Default tax rate in basis points (e.g., 1300 = 13.00%, 0 = 0.00%).
  static const int defaultTaxRateBps = 0;

  /// Duplicate barcode camera scan cooldown window.
  static const Duration scanDebounceDuration = Duration(milliseconds: 1500);
}
