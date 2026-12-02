import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'more_navigation_drawer.dart';

/// Provides [openMenu] to descendants (usually from [HomeScreen]).
class MoreMenuScope extends InheritedWidget {
  const MoreMenuScope({
    super.key,
    required this.openMenu,
    required super.child,
  });

  final VoidCallback openMenu;

  static MoreMenuScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MoreMenuScope>();
  }

  /// Opens the shared More menu drawer when available.
  static void open(BuildContext context) {
    final scope = maybeOf(context);
    if (scope != null) {
      scope.openMenu();
      return;
    }
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.hasDrawer) {
      scaffold.openDrawer();
      return;
    }
    // Pushed routes outside the home shell: present the same drawer modally.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.88,
        child: const MoreNavigationDrawer(asSheet: true),
      ),
    );
  }

  @override
  bool updateShouldNotify(MoreMenuScope oldWidget) =>
      openMenu != oldWidget.openMenu;
}

/// AppBar control that opens the More navigation menu on any page.
class MoreMenuButton extends StatelessWidget {
  const MoreMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.tr('moreOpenMenu'),
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => MoreMenuScope.open(context),
    );
  }
}
