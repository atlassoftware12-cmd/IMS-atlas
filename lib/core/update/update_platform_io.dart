import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Release file for this device (names match the GitHub release assets).
String? updateAssetName() {
  if (Platform.isWindows) return 'AtlasIMS-Windows-Setup.exe';
  if (Platform.isMacOS) return 'AtlasIMS-macOS.dmg';
  if (Platform.isAndroid) {
    return switch (Abi.current()) {
      Abi.androidArm64 => 'AtlasIMS-Android-arm64.apk',
      Abi.androidArm => 'AtlasIMS-Android-armv7.apk',
      _ => 'AtlasIMS-Android.apk',
    };
  }
  return null;
}

/// Mac: Downloads (so the user can find it); elsewhere: the app cache.
Future<String> updateDownloadPath(String fileName) async {
  final dir = Platform.isMacOS
      ? (await getDownloadsDirectory() ?? await getTemporaryDirectory())
      : await getTemporaryDirectory();
  return p.join(dir.path, fileName);
}

Future<bool> launchUpdate(String path) async {
  if (Platform.isWindows) {
    // Inno Setup: install quietly, close this app, then start the new one
    // (see windows/installer/AtlasIMS.iss). Windows may ask for
    // permission once because AtlasIMS lives in Program Files.
    await Process.start(path, const [
      '/VERYSILENT',
      '/SUPPRESSMSGBOXES',
      '/NORESTART',
      '/CLOSEAPPLICATIONS',
    ], mode: ProcessStartMode.detached);
    exit(0);
  }
  if (Platform.isAndroid) {
    // Android shows its own "Install" screen; apps outside the Play Store
    // can't install silently.
    final result = await OpenFilex.open(
      path,
      type: 'application/vnd.android.package-archive',
    );
    return result.type == ResultType.done;
  }
  if (Platform.isMacOS) {
    // Opens the disk image in Finder; the user drags AtlasIMS onto
    // Applications and chooses Replace.
    return launchUrl(Uri.file(path));
  }
  return false;
}
