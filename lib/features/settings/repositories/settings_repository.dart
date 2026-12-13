import 'package:atlasims/core/error/exceptions.dart';
import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/models/app_settings_model.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/services/database_tables.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/core/typedef/typedefs.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';

/// Contract for loading and persisting store and application settings.
abstract interface class SettingsRepository {
  ResultFuture<AppSettingsModel> getSettings();
  ResultFuture<AppSettingsModel> updateSettings(AppSettingsModel settings);
  ResultFuture<ThemeMode> updateThemeMode(ThemeMode mode);
}

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl({
    required this._databaseService,
    required this._preferencesService,
  });

  final DatabaseService _databaseService;
  final PreferencesService _preferencesService;

  @override
  ResultFuture<AppSettingsModel> getSettings() async {
    try {
      final db = await _databaseService.database;
      final rows = await db.query(
        DatabaseTables.settings,
        where: 'id = ?',
        whereArgs: const [1],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw const NotFoundException('Settings row not initialized.');
      }

      final row = rows.first;
      return Right(
        AppSettingsModel(
          id: row['id'] as int,
          storeName: row['store_name'] as String,
          storeAddress: row['store_address'] as String?,
          storePhone: row['store_phone'] as String?,
          currencySymbol: row['currency_symbol'] as String,
          defaultTaxRateBps: row['default_tax_rate_bps'] as int,
          allowNegativeStock: (row['allow_negative_stock'] as int) == 1,
          themeMode: row['theme_mode'] as String,
          ean13Prefix: row['ean13_prefix'] as String,
          updatedAt: row['updated_at'] as String,
        ),
      );
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<AppSettingsModel> updateSettings(AppSettingsModel settings) async {
    try {
      final now = DateTime.now().toIso8601String();
      final updated = settings.copyWith(updatedAt: now);
      final db = await _databaseService.database;

      await db.update(
        DatabaseTables.settings,
        {
          'store_name': updated.storeName.trim(),
          'store_address': updated.storeAddress?.trim(),
          'store_phone': updated.storePhone?.trim(),
          'currency_symbol': updated.currencySymbol.trim(),
          'default_tax_rate_bps': updated.defaultTaxRateBps,
          'allow_negative_stock': updated.allowNegativeStock ? 1 : 0,
          'theme_mode': updated.themeMode,
          'ean13_prefix': updated.ean13Prefix.trim(),
          'updated_at': updated.updatedAt,
        },
        where: 'id = ?',
        whereArgs: const [1],
      );

      await Future.wait([
        _preferencesService.setStoreName(updated.storeName),
        _preferencesService.setCurrencySymbol(updated.currencySymbol),
        _preferencesService.setTaxRateBps(updated.defaultTaxRateBps),
        _preferencesService.setAllowOverStockSales(updated.allowNegativeStock),
        _preferencesService.setBarcodePrefix(updated.ean13Prefix),
        _preferencesService.setThemeMode(_parseThemeMode(updated.themeMode)),
      ]);

      return Right(updated);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  ResultFuture<ThemeMode> updateThemeMode(ThemeMode mode) async {
    try {
      final now = DateTime.now().toIso8601String();
      final db = await _databaseService.database;
      await db.update(
        DatabaseTables.settings,
        {'theme_mode': mode.name, 'updated_at': now},
        where: 'id = ?',
        whereArgs: const [1],
      );
      await _preferencesService.setThemeMode(mode);
      return Right(mode);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  static ThemeMode _parseThemeMode(String raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
