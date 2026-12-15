import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/licence/licence_gate.dart';
import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/route/app_router.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/widgets/app_restarter.dart';
import 'package:atlasims/features/barcode/bloc/barcode_bloc.dart';
import 'package:atlasims/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:atlasims/features/inventory/bloc/inventory_bloc.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_bloc.dart';
import 'package:atlasims/features/product/bloc/product_bloc.dart';
import 'package:atlasims/features/product/bloc/product_event.dart';
import 'package:atlasims/features/sales/bloc/sales_bloc.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/settings/bloc/settings_event.dart';
import 'package:atlasims/features/settings/bloc/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const AppRestarter(child: AtlasImsApp()));
}

/// Root widget for AtlasIMS (Atlas Inventory Management System).
class AtlasImsApp extends StatefulWidget {
  const AtlasImsApp({super.key});

  @override
  State<AtlasImsApp> createState() => _AtlasImsAppState();
}

class _AtlasImsAppState extends State<AtlasImsApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsBloc>(
          create: (_) => sl<SettingsBloc>()..add(const LoadSettingsEvent()),
        ),
        BlocProvider<ProductBloc>(
          create: (_) => sl<ProductBloc>()..add(const LoadProductsEvent()),
        ),
        BlocProvider<BarcodeBloc>(create: (_) => sl<BarcodeBloc>()),
        BlocProvider<PosBloc>(create: (_) => sl<PosBloc>()),
        BlocProvider<InventoryBloc>(create: (_) => sl<InventoryBloc>()),
        BlocProvider<SalesBloc>(create: (_) => sl<SalesBloc>()),
        BlocProvider<DashboardBloc>(create: (_) => sl<DashboardBloc>()),
      ],
      child: BlocBuilder<SettingsBloc, SettingsState>(
        buildWhen: (previous, current) =>
            previous.themeMode != current.themeMode,
        builder: (context, state) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: state.themeMode,
            routerConfig: _router,
            builder: (context, child) => LicenceGate(
              service: sl<LicenceService>(),
              navigatorKey: AppRouter.rootNavigatorKey,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
