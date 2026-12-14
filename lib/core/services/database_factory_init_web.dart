import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Resolves the IndexedDB-backed SQLite [DatabaseFactory] for Flutter Web.
DatabaseFactory resolvePlatformDatabaseFactory() => databaseFactoryFfiWeb;

/// Unused on web: the database is named, not placed in a folder.
Future<String> resolveDatabaseDirectory(DatabaseFactory factory) async => '';
