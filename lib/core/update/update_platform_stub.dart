/// Release file for this device, or null when in-app updates aren't
/// supported here.
String? updateAssetName() => null;

/// Where to save the download.
Future<String> updateDownloadPath(String fileName) async =>
    throw UnsupportedError('Updates are not supported on this platform.');

/// Starts installing the downloaded file. Returns false if it couldn't.
Future<bool> launchUpdate(String path) async => false;
