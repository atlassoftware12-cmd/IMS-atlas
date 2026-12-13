import 'package:atlasims/core/utils/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Exposes drawer control from [AppShell] to nested module pages on mobile.
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  final VoidCallback openDrawer;

  static AppShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppShellScope>();
  }

  @override
  bool updateShouldNotify(AppShellScope oldWidget) => false;
}

/// Navigation item metadata for the 7 primary AtlasIMS modules.
class NavDestinationItem {
  const NavDestinationItem({
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.selectedIcon,
    required this.branchIndex,
  });

  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
  final int branchIndex;
}

/// Responsive navigation shell wrapping the 7 primary branches of AtlasIMS.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<NavDestinationItem> destinations = [
    NavDestinationItem(
      label: 'Dashboard',
      shortLabel: 'Home',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      branchIndex: 0,
    ),
    NavDestinationItem(
      label: 'POS / Billing',
      shortLabel: 'POS',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale,
      branchIndex: 1,
    ),
    NavDestinationItem(
      label: 'Products',
      shortLabel: 'Products',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      branchIndex: 2,
    ),
    NavDestinationItem(
      label: 'Barcode Generator',
      shortLabel: 'Barcode',
      icon: Icons.qr_code_2_outlined,
      selectedIcon: Icons.qr_code_2,
      branchIndex: 3,
    ),
    NavDestinationItem(
      label: 'Inventory',
      shortLabel: 'Stock',
      icon: Icons.warehouse_outlined,
      selectedIcon: Icons.warehouse,
      branchIndex: 4,
    ),
    NavDestinationItem(
      label: 'Sales History',
      shortLabel: 'Sales',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      branchIndex: 5,
    ),
    NavDestinationItem(
      label: 'Settings',
      shortLabel: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      branchIndex: 6,
    ),
  ];

  static const List<int> _mobileBottomBranches = [0, 1, 2, 3, 4];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _onSelectBranch(int index, {bool closeDrawer = false}) {
    if (closeDrawer) {
      _scaffoldKey.currentState?.closeDrawer();
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 840;
    final extendedRail = width >= 1180;
    final currentIndex = widget.navigationShell.currentIndex;

    if (useRail) {
      return AppShellScope(
        openDrawer: _openDrawer,
        child: Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: currentIndex,
                extended: extendedRail,
                onDestinationSelected: _onSelectBranch,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  child: Column(
                    children: [
                      Icon(
                        Icons.storefront_rounded,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      if (extendedRail) ...[
                        const SizedBox(height: 6),
                        Text(
                          AppConstants.appName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                destinations: [
                  for (final item in AppShell.destinations)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: widget.navigationShell),
            ],
          ),
        ),
      );
    }

    final bottomSelectedIndex = AppShell._mobileBottomBranches.indexOf(currentIndex);

    return AppShellScope(
      openDrawer: _openDrawer,
      child: Scaffold(
        key: _scaffoldKey,
        resizeToAvoidBottomInset: false,
        drawer: NavigationDrawer(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) =>
              _onSelectBranch(index, closeDrawer: true),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppConstants.appName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppConstants.developerName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const Divider(),
            for (final item in AppShell.destinations)
              NavigationDrawerDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 185),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
        body: widget.navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: bottomSelectedIndex >= 0 ? bottomSelectedIndex : 0,
          onDestinationSelected: (pos) =>
              _onSelectBranch(AppShell._mobileBottomBranches[pos]),
          destinations: [
            for (final branchIdx in AppShell._mobileBottomBranches)
              NavigationDestination(
                icon: Icon(AppShell.destinations[branchIdx].icon),
                selectedIcon: Icon(AppShell.destinations[branchIdx].selectedIcon),
                label: AppShell.destinations[branchIdx].shortLabel,
              ),
          ],
        ),
      ),
    );
  }
}
