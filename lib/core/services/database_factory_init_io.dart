import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _ffiInitialized = false;

/// Resolves the SQLite [DatabaseFactory] for mobile and desktop platforms.
DatabaseFactory resolvePlatformDatabaseFactory() {
  if (Platform.isWindows || Platform.isLinux) {
    if (!_ffiInitialized) {
      sqfliteFfiInit();
      _ffiInitialized = true;
    }
    return databaseFactoryFfi;
  }
  return databaseFactory;
}

/// Folder that holds the database file.
///
/// On Windows and Linux the FFI factory's default is a folder under the
/// current working directory, which for an installed app is the install
/// folder (e.g. C:\Program Files\AtlasIMS) and not writable by normal
/// users. Use the per-user application support folder instead
/// (%APPDATA%\<company>\<app> on Windows, ~/.local/share/<app> on Linux).
Future<String> resolveDatabaseDirectory(DatabaseFactory factory) async {
  if (Platform.isWindows || Platform.isLinux) {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return dir.path;
  }
  return factory.getDatabasesPath();
}
