import 'package:web/web.dart' as web;

/// The browser version has no installer: reloading loads the new version.
String? updateAssetName() => '';

Future<String> updateDownloadPath(String fileName) async => '';

Future<bool> launchUpdate(String path) async {
  web.window.location.reload();
  return true;
}
