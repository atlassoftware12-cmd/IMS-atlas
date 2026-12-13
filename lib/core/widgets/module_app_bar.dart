import 'package:atlasims/core/widgets/app_shell.dart';
import 'package:flutter/material.dart';

/// Standard AppBar for top-level AtlasIMS module pages.
///
/// Automatically shows a drawer toggle button on narrow screens where the
/// persistent [NavigationRail] is hidden.
class ModuleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ModuleAppBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
  });

  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 840;
    final shellScope = AppShellScope.maybeOf(context);

    return AppBar(
      leading: isNarrow && shellScope != null
          ? IconButton(
              icon: const Icon(Icons.menu),
              tooltip: 'Open navigation menu',
              onPressed: shellScope.openDrawer,
            )
          : null,
      title: Text(title),
      actions: actions,
      bottom: bottom,
    );
  }
}
