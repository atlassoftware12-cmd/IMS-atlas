import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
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
    NavDestinationItem(
      label: 'Customers',
      shortLabel: 'Customers',
      icon: Icons.people_outline_rounded,
      selectedIcon: Icons.people_rounded,
      branchIndex: 7,
    ),
    NavDestinationItem(
      label: 'Purchases',
      shortLabel: 'Purchases',
      icon: Icons.local_shipping_outlined,
      selectedIcon: Icons.local_shipping_rounded,
      branchIndex: 8,
    ),
  ];

  /// Sidebar grouping: (group label, branch indexes). Settings sits apart.
  static const List<(String?, List<int>)> _groups = [
    (null, [0]),
    ('Sell', [1, 5, 7]),
    ('Stock', [2, 4, 8, 3]),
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
          backgroundColor: context.palette.navBg,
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
            indicatorColor: Colors.transparent,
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
    final storeName = context.select<SettingsBloc, String>(
      (b) => b.state.settings?.storeName ?? AppConstants.defaultStoreName,
    );

    // Pages are numbered in sidebar order: 01 Dashboard, 02 Point of Sale...
    final order = [
      for (final (_, branches) in AppShell._groups) ...branches,
      AppShell._settingsBranch,
    ];
    Widget item(int branch) => _NavItem(
      item: AppShell.destinations[branch],
      number: order.indexOf(branch) + 1,
      selected: currentIndex == branch,
      expanded: expanded,
      onTap: () => onSelect(branch),
    );

    return AnimatedContainer(
      duration: Motion.of(context, Motion.base),
      curve: Motion.curve,
      width: expanded ? 240 : 72,
      decoration: BoxDecoration(
        color: context.palette.navBg,
        border: Border(right: BorderSide(color: context.palette.navLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Brand(expanded: expanded),
          if (expanded) _StoreLine(storeName: storeName),
          const SizedBox(height: AppSpace.sm),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final (label, branches) in AppShell._groups) ...[
                  if (label != null)
                    expanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.xl,
                              AppSpace.xl,
                              AppSpace.lg,
                              AppSpace.sm,
                            ),
                            child: Text(
                              label.toUpperCase(),
                              style: AppTypography.overline(
                                context.palette.navMuted,
                              ),
                            ),
                          )
                        : Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: AppSpace.md,
                              horizontal: AppSpace.lg,
                            ),
                            child: Divider(color: context.palette.navLine),
                          ),
                  for (final b in branches) item(b),
                ],
              ],
            ),
          ),
          Divider(color: context.palette.navLine),
          // Gold marker on Settings while an update is waiting there.
          ListenableBuilder(
            listenable: sl<LicenceService>(),
            builder: (context, _) => _NavItem(
              item: AppShell.destinations[AppShell._settingsBranch],
              number: order.indexOf(AppShell._settingsBranch) + 1,
              selected: currentIndex == AppShell._settingsBranch,
              expanded: expanded,
              badge: sl<LicenceService>().updateAvailable,
              onTap: () => onSelect(AppShell._settingsBranch),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.xs,
                AppSpace.lg,
                AppSpace.lg,
              ),
              child: Text(
                'v${AppConstants.appVersion}',
                style: AppTypography.overline(context.palette.navMuted),
              ),
            )
          else
            const SizedBox(height: AppSpace.lg),
        ],
      ),
    );
  }
}

/// Logo and wordmark at the top of the sidebar.
class _Brand extends StatelessWidget {
  const _Brand({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final mark = Image.asset(
      'assets/branding/logo_mark.png',
      width: 30,
      height: 30,
      filterQuality: FilterQuality.medium,
    );
    return SizedBox(
      height: 72,
      child: expanded
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
              child: Row(
                children: [
                  mark,
                  const SizedBox(width: AppSpace.md),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'ATLAS',
                          style: TextStyle(color: context.palette.navStrong),
                        ),
                        TextSpan(
                          text: ' IMS',
                          style: TextStyle(color: context.palette.navAccent),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            )
          : Center(
              child: Tooltip(message: AppConstants.appName, child: mark),
            ),
    );
  }
}

/// The shop this copy belongs to, under the logo.
class _StoreLine extends StatelessWidget {
  const _StoreLine({required this.storeName});

  final String storeName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.palette.navLine),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STORE',
            style: AppTypography.overline(context.palette.navMuted),
          ),
          const SizedBox(height: 2),
          Text(
            storeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: context.palette.navStrong,
              fontWeight: FontWeight.w600,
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
    required this.number,
    required this.selected,
    required this.expanded,
    required this.onTap,
    this.badge = false,
  });

  final NavDestinationItem item;
  final int number;

  /// Shows a small gold square (e.g. "update available").
  final bool badge;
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
    final p = context.palette;
    final isDark = theme.brightness == Brightness.dark;
    final color = selected
        ? (isDark ? p.navStrong : p.navAccent)
        : _hover
        ? p.navStrong
        : p.navText;
    final duration = Motion.of(context, Motion.fast);

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: duration,
          height: 44,
          color: selected || _hover
              ? context.palette.navHover
              : Colors.transparent,
          child: Row(
            children: [
              // Gold bar marks the current page.
              AnimatedContainer(
                duration: duration,
                width: 3,
                color: selected
                    ? context.palette.navAccent
                    : Colors.transparent,
              ),
              if (expanded) ...[
                const SizedBox(width: AppSpace.xl - 3),
                SizedBox(
                  width: 26,
                  child: Text(
                    widget.number.toString().padLeft(2, '0'),
                    style: AppTypography.overline(
                      selected
                          ? context.palette.navAccent
                          : context.palette.navMuted,
                    ),
                  ),
                ),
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
                if (widget.badge) ...[
                  SizedBox.square(
                    dimension: 7,
                    child: ColoredBox(color: context.palette.navAccent),
                  ),
                  const SizedBox(width: AppSpace.sm),
                ],
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 17,
                  color: selected
                      ? context.palette.navAccent
                      : context.palette.navMuted,
                ),
                const SizedBox(width: AppSpace.lg),
              ] else
                Expanded(
                  child: Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: 20,
                          color: selected ? context.palette.navAccent : color,
                        ),
                        if (widget.badge)
                          Positioned(
                            right: -4,
                            top: -3,
                            child: SizedBox.square(
                              dimension: 7,
                              child: ColoredBox(
                                color: context.palette.navAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: expanded
          ? tile
          : Tooltip(message: item.label, preferBelow: false, child: tile),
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
      child: widget.child,
    );
  }
}
