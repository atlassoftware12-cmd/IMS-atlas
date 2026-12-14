import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/app_shell.dart';
import 'package:flutter/material.dart';

/// Page header for top-level modules: title, optional one-line description,
/// and right-aligned actions. On narrow screens it adds the menu button that
/// opens the navigation drawer.
class ModuleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ModuleAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  static const double _height = 68;

  @override
  Size get preferredSize =>
      Size.fromHeight(_height + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isNarrow = width < AppShell.railBreakpoint;
    final shellScope = AppShellScope.maybeOf(context);
    final theme = Theme.of(context);
    final showSubtitle = subtitle != null && width >= 600;
    final horizontal = width >= 1100
        ? AppSpace.xxl
        : (width >= 600 ? AppSpace.xl : AppSpace.lg);

    return AppBar(
      toolbarHeight: _height,
      titleSpacing: isNarrow && shellScope != null ? 4 : horizontal,
      leading: isNarrow && shellScope != null
          ? IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Open navigation menu',
              onPressed: shellScope.openDrawer,
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: isNarrow
                ? theme.textTheme.titleLarge
                : theme.textTheme.headlineSmall,
          ),
          if (showSubtitle) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
      actions: [
        ...?actions,
        SizedBox(width: horizontal - AppSpace.sm),
      ],
      bottom: bottom,
    );
  }
}
