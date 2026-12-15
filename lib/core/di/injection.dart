import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/network/api_client.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:atlasims/core/storage/secure_storage_service.dart';
import 'package:atlasims/features/barcode/bloc/barcode_bloc.dart';
import 'package:atlasims/features/barcode/repositories/barcode_repository.dart';
import 'package:atlasims/features/barcode/repositories/label_export_service.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_local_data_source.dart';
import 'package:atlasims/features/dashboard/repositories/dashboard_repository.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/inventory/repositories/inventory_local_data_source.dart';
import 'package:atlasims/features/inventory/repositories/inventory_repository.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_bloc.dart';
import 'package:atlasims/features/pos/repositories/invoice_pdf_service.dart';
import 'package:atlasims/features/pos/repositories/pos_local_data_source.dart';
import 'package:atlasims/features/pos/repositories/pos_repository.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:atlasims/features/returns/returns_service.dart';
import 'package:atlasims/features/customers/customers_service.dart';
import 'package:atlasims/features/purchases/purchases_service.dart';
import 'package:atlasims/core/backup/backup_service.dart';
import 'package:atlasims/core/demo/sample_data_service.dart';
import 'package:atlasims/features/reports/daily_report.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/sales/repositories/sales_local_data_source.dart';
import 'package:atlasims/features/sales/repositories/sales_repository.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/settings/repositories/settings_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global GetIt service locator for AtlasIMS.
final GetIt sl = GetIt.instance;

/// Initializes core services, repositories, and BLoCs in dependency order.
Future<void> configureDependencies({
  SharedPreferences? sharedPreferencesOverride,
  DatabaseService? databaseServiceOverride,
  FlutterSecureStorage? secureStorageOverride,
  bool enforceLicence = true,
}) async {
  // Core Storage & Preferences
  final prefs =
      sharedPreferencesOverride ?? await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  sl.registerLazySingleton<PreferencesService>(() => PreferencesService(sl()));

  // Licence: cached on the device, so this is instant and works offline.
  sl.registerSingleton<LicenceService>(
    enforceLicence
        ? (LicenceService(prefs)..load())
        : LicenceService.disabled(prefs),
  );

  final secureStorage = secureStorageOverride ?? const FlutterSecureStorage();
  sl.registerSingleton<FlutterSecureStorage>(secureStorage);
  sl.registerLazySingleton<SecureStorageService>(
    () => SecureStorageService(sl()),
  );

  // Core Database
  final dbService = databaseServiceOverride ?? DatabaseService();
  await dbService.init();
  sl.registerSingleton<DatabaseService>(dbService);

  // Core Network
  sl.registerLazySingleton<ApiClient>(() => ApiClient());

  // Settings Feature
  sl.registerLazySingleton<SettingsRepository>(
    () =>
        SettingsRepositoryImpl(databaseService: sl(), preferencesService: sl()),
  );
  sl.registerFactory<SettingsBloc>(
    () => SettingsBloc(
      settingsRepository: sl(),
      initialThemeMode: sl<PreferencesService>().getThemeMode(),
    ),
  );

  // Product Feature
  sl.registerLazySingleton<ProductLocalDataSource>(
    () => ProductLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(sl()),
  );
  sl.registerFactory<ProductBloc>(() => ProductBloc(productRepository: sl()));

  // Barcode Feature
  sl.registerLazySingleton<LabelExportService>(
    () => const LabelExportService(),
  );
  sl.registerLazySingleton<BarcodeRepository>(
    () => BarcodeRepositoryImpl(databaseService: sl(), productDataSource: sl()),
  );
  sl.registerFactory<BarcodeBloc>(
    () => BarcodeBloc(
      barcodeRepository: sl(),
      productRepository: sl(),
      labelExportService: sl(),
    ),
  );

  // POS Feature
  sl.registerLazySingleton<InvoicePdfService>(() => const InvoicePdfService());
  sl.registerLazySingleton<PosLocalDataSource>(
    () => PosLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<PosRepository>(() => PosRepositoryImpl(sl()));
  sl.registerFactory<PosBloc>(
    () => PosBloc(posRepository: sl(), productRepository: sl()),
  );

  // Inventory Feature
  sl.registerLazySingleton<InventoryLocalDataSource>(
    () => InventoryLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<InventoryRepository>(
    () => InventoryRepositoryImpl(sl()),
  );
  sl.registerFactory<InventoryBloc>(
    () => InventoryBloc(inventoryRepository: sl(), productRepository: sl()),
  );

  // Sales History Feature
  sl.registerLazySingleton<SalesLocalDataSource>(
    () => SalesLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<SalesRepository>(() => SalesRepositoryImpl(sl()));
  sl.registerFactory<SalesBloc>(() => SalesBloc(salesRepository: sl()));
  sl.registerLazySingleton<ReturnsService>(() => ReturnsService(sl()));
  sl.registerLazySingleton<CustomersService>(() => CustomersService(sl()));
  sl.registerLazySingleton<PurchasesService>(() => PurchasesService(sl()));
  sl.registerLazySingleton<BackupService>(() => BackupService(sl(), sl()));
  sl.registerLazySingleton<SampleDataService>(
    () => SampleDataService(sl(), sl(), sl(), sl()),
  );
  sl.registerLazySingleton<DailyReportService>(
    () => DailyReportService(sl(), sl()),
  );

  // Dashboard Feature
  sl.registerLazySingleton<DashboardLocalDataSource>(
    () => DashboardLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl()),
  );
  sl.registerFactory<DashboardBloc>(
    () => DashboardBloc(dashboardRepository: sl()),
  );
}

/// Resets registered dependencies (primarily used in tests).
Future<void> resetDependencies() => sl.reset();
