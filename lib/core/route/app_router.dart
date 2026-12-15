import 'package:atlasims/features/customers/customers_page.dart';
import 'package:atlasims/features/purchases/purchases_page.dart';
import 'package:atlasims/core/pages/not_found_page.dart';
import 'package:atlasims/core/route/app_routes.dart';
import 'package:atlasims/core/widgets/app_shell.dart';
import 'package:atlasims/features/barcode/page/barcode_page.dart';
import 'package:atlasims/features/dashboard/page/dashboard_page.dart';
import 'package:atlasims/features/inventory/page/inventory_page.dart';
import 'package:atlasims/features/pos/page/pos_page.dart';
import 'package:atlasims/features/product/page/product_detail_page.dart';
import 'package:atlasims/features/product/page/product_form_page.dart';
import 'package:atlasims/features/product/page/product_list_page.dart';
import 'package:atlasims/features/sales/page/sales_history_page.dart';
import 'package:atlasims/features/settings/page/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Application router using [StatefulShellRoute.indexedStack] so each
/// module (especially POS billing & scanner) preserves state across tabs.
abstract final class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter createRouter({String initialLocation = AppRoutes.dashboard}) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      errorBuilder: (context, state) => NotFoundPage(path: state.uri.toString()),
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AppShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.dashboard,
                  name: 'dashboard',
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.pos,
                  name: 'pos',
                  builder: (context, state) => const PosPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.products,
                  name: 'products',
                  builder: (context, state) => const ProductListPage(),
                  routes: [
                    GoRoute(
                      path: 'new',
                      name: 'product-new',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) => ProductFormPage(
                        initialBarcode: state.uri.queryParameters['barcode'],
                      ),
                    ),
                    GoRoute(
                      path: ':id',
                      name: 'product-detail',
                      parentNavigatorKey: rootNavigatorKey,
                      builder: (context, state) {
                        final id = int.tryParse(
                          state.pathParameters['id'] ?? '',
                        );
                        if (id == null) {
                          return NotFoundPage(path: state.uri.toString());
                        }
                        return ProductDetailPage(productId: id);
                      },
                      routes: [
                        GoRoute(
                          path: 'edit',
                          name: 'product-edit',
                          parentNavigatorKey: rootNavigatorKey,
                          builder: (context, state) {
                            final id = int.tryParse(
                              state.pathParameters['id'] ?? '',
                            );
                            if (id == null) {
                              return NotFoundPage(path: state.uri.toString());
                            }
                            return ProductFormPage(productId: id);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.barcode,
                  name: 'barcode',
                  builder: (context, state) => const BarcodePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.inventory,
                  name: 'inventory',
                  builder: (context, state) => const InventoryPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.sales,
                  name: 'sales',
                  builder: (context, state) => const SalesHistoryPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.settings,
                  name: 'settings',
                  builder: (context, state) => const SettingsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.customers,
                  name: 'customers',
                  builder: (context, state) => const CustomersPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.purchases,
                  name: 'purchases',
                  builder: (context, state) => const PurchasesPage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
