import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/widgets/motion.dart';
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
              Expanded(
                child: _BranchTransition(
                  index: currentIndex,
                  child: widget.navigationShell,
                ),
              ),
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
          backgroundColor: AppColors.sidebar,
          shape: const RoundedRectangleBorder(),
          child: SafeArea(
            child: _Sidebar(
              expanded: true,
              currentIndex: currentIndex,
              onSelect: (i) => _onSelectBranch(i, closeDrawer: true),
            ),
          ),
        ),
        body: _BranchTransition(
          index: currentIndex,
          child: widget.navigationShell,
        ),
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

    return AnimatedContainer(
      duration: Motion.of(context, Motion.base),
      curve: Motion.curve,
      width: expanded ? 248 : 76,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sidebar, Color(0xFF151A36)],
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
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
                              label.toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.sidebarMuted,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.md,
                              horizontal: AppSpace.md,
                            ),
                            child: Divider(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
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
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        initial,
        style: theme.textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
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
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.sidebarMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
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
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final expanded = widget.expanded;
    final item = widget.item;
    final color = selected
        ? Colors.white
        : (_hover ? Colors.white : AppColors.sidebarText);
    final duration = Motion.of(context, Motion.base);

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Motion.curve,
          height: 42,
          padding: EdgeInsets.symmetric(horizontal: expanded ? AppSpace.md : 0),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.brandGradient : null,
            color: selected
                ? null
                : (_hover ? AppColors.sidebarHover : Colors.transparent),
            borderRadius: BorderRadius.circular(AppSpace.radius + 2),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.brand.withValues(alpha: 0.4),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisAlignment: expanded
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: duration,
                curve: Motion.spring,
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: color,
                ),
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
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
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

/// Fades and lifts the page in whenever the selected branch changes,
/// without rebuilding the branch (state in each tab is kept).
class _BranchTransition extends StatefulWidget {
  const _BranchTransition({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_BranchTransition> createState() => _BranchTransitionState();
}

class _BranchTransitionState extends State<_BranchTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.base,
    value: 1,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Motion.curve,
  );

  @override
  void didUpdateWidget(_BranchTransition old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !Motion.reduced(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(_t),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(_t),
        child: widget.child,
      ),
    );
  }
}
