import 'package:sqflite/sqflite.dart';

DatabaseFactory resolvePlatformDatabaseFactory() => databaseFactory;

Future<String> resolveDatabaseDirectory(DatabaseFactory factory) =>
    factory.getDatabasesPath();
