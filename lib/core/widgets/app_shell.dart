import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

/// Navigation item metadata for the primary AtlasIMS modules.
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

/// Responsive shell: full sidebar on desktop, icon rail on tablets,
/// bottom bar plus drawer on phones.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Below this width the sidebar is replaced by a bottom bar and drawer.
  static const double railBreakpoint = 840;

  /// At or above this width the sidebar shows labels.
  static const double sidebarBreakpoint = 1100;

  /// Branch indexes follow the router's branch order.
  static const List<NavDestinationItem> destinations = [
    NavDestinationItem(
      label: 'Dashboard',
      shortLabel: 'Home',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
      branchIndex: 0,
    ),
    NavDestinationItem(
      label: 'Point of Sale',
      shortLabel: 'POS',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale_rounded,
      branchIndex: 1,
    ),
    NavDestinationItem(
      label: 'Products',
      shortLabel: 'Products',
      icon: Icons.sell_outlined,
      selectedIcon: Icons.sell_rounded,
      branchIndex: 2,
    ),
    NavDestinationItem(
      label: 'Barcodes',
      shortLabel: 'Barcodes',
      icon: Icons.qr_code_2_rounded,
      selectedIcon: Icons.qr_code_2_rounded,
      branchIndex: 3,
    ),
    NavDestinationItem(
      label: 'Inventory',
      shortLabel: 'Stock',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
      branchIndex: 4,
    ),
    NavDestinationItem(
      label: 'Sales',
      shortLabel: 'Sales',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      branchIndex: 5,
    ),
    NavDestinationItem(
      label: 'Settings',
      shortLabel: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      branchIndex: 6,
    ),
  ];

  /// Sidebar grouping: (group label, branch indexes). Settings sits apart.
  static const List<(String?, List<int>)> _groups = [
    (null, [0]),
    ('Sell', [1, 5]),
    ('Stock', [2, 4, 3]),
  ];
  static const int _settingsBranch = 6;

  static const List<int> _mobileBottomBranches = [0, 1, 2, 4, 5];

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

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final currentIndex = widget.navigationShell.currentIndex;

    if (width >= AppShell.railBreakpoint) {
      final expanded = width >= AppShell.sidebarBreakpoint;
      return AppShellScope(
        openDrawer: _openDrawer,
        child: Scaffold(
          body: Row(
            children: [
              _Sidebar(
                expanded: expanded,
                currentIndex: currentIndex,
                onSelect: _onSelectBranch,
              ),
              VerticalDivider(width: 1, color: context.palette.border),
              Expanded(child: widget.navigationShell),
            ],
          ),
        ),
      );
    }

    final bottomSelectedIndex = AppShell._mobileBottomBranches.indexOf(
      currentIndex,
    );

    return AppShellScope(
      openDrawer: _openDrawer,
      child: Scaffold(
        key: _scaffoldKey,
        resizeToAvoidBottomInset: false,
        drawer: Drawer(
          width: 280,
          shape: const RoundedRectangleBorder(),
          child: SafeArea(
            child: _Sidebar(
              expanded: true,
              currentIndex: currentIndex,
              onSelect: (i) => _onSelectBranch(i, closeDrawer: true),
            ),
          ),
        ),
        body: widget.navigationShell,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.palette.border)),
          ),
          child: NavigationBar(
            selectedIndex: bottomSelectedIndex >= 0 ? bottomSelectedIndex : 0,
            onDestinationSelected: (pos) =>
                _onSelectBranch(AppShell._mobileBottomBranches[pos]),
            // When the current page is only reachable from the drawer, show
            // no bottom item as selected rather than a misleading one.
            indicatorColor: bottomSelectedIndex >= 0
                ? null
                : Colors.transparent,
            destinations: [
              for (final branchIdx in AppShell._mobileBottomBranches)
                NavigationDestination(
                  icon: Icon(AppShell.destinations[branchIdx].icon),
                  selectedIcon: Icon(
                    bottomSelectedIndex >= 0
                        ? AppShell.destinations[branchIdx].selectedIcon
                        : AppShell.destinations[branchIdx].icon,
                  ),
                  label: AppShell.destinations[branchIdx].shortLabel,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.expanded,
    required this.currentIndex,
    required this.onSelect,
  });

  final bool expanded;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final storeName = context.select<SettingsBloc, String>(
      (b) => b.state.settings?.storeName ?? AppConstants.defaultStoreName,
    );

    Widget item(int branch) => _NavItem(
      item: AppShell.destinations[branch],
      selected: currentIndex == branch,
      expanded: expanded,
      onTap: () => onSelect(branch),
    );

    return Container(
      width: expanded ? 240 : 72,
      color: theme.colorScheme.surface,
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpace.md : AppSpace.md,
        vertical: AppSpace.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StoreIdentity(storeName: storeName, expanded: expanded),
          const SizedBox(height: AppSpace.xl),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final (label, branches) in AppShell._groups) ...[
                  if (label != null)
                    expanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.md,
                              AppSpace.lg,
                              AppSpace.md,
                              AppSpace.sm,
                            ),
                            child: Text(
                              label,
                              style: theme.textTheme.labelSmall,
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.md,
                              horizontal: AppSpace.md,
                            ),
                            child: Divider(color: palette.border),
                          ),
                  for (final b in branches) item(b),
                ],
              ],
            ),
          ),
          item(AppShell._settingsBranch),
        ],
      ),
    );
  }
}

class _StoreIdentity extends StatelessWidget {
  const _StoreIdentity({required this.storeName, required this.expanded});

  final String storeName;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = storeName.trim().isEmpty
        ? 'A'
        : storeName.trim()[0].toUpperCase();
    final mark = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Text(
        initial,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onPrimary,
          height: 1,
        ),
      ),
    );

    if (!expanded) {
      return Center(
        child: Tooltip(message: storeName, child: mark),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: Row(
        children: [
          mark,
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(AppConstants.appName, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final NavDestinationItem item;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final color = selected ? palette.textPrimary : palette.textSecondary;

    final tile = Material(
      color: selected ? palette.subtle : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpace.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? AppSpace.md : 0,
            ),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 19,
                  color: color,
                ),
                if (expanded) ...[
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: color,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: expanded
            ? tile
            : Tooltip(message: item.label, preferBelow: false, child: tile),
      ),
    );
  }
}
