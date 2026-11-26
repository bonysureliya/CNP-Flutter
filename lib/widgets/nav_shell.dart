import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icons.dart';

/// Height the floating bar takes from the bottom of the screen (bar + gap). Pages add it to their bottom
/// padding so the last item can scroll clear of the bar.
const navBarClearance = 64.0 + 16.0 + 16.0;

/// Scaffold for the three tabs, with the floating navigation bar over the content.
class NavShell extends StatelessWidget {
  const NavShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    _NavItem('Notifications', AppIcons.bell, AppIcons.bellFill),
    _NavItem('Homes', AppIcons.house, AppIcons.houseFill),
    _NavItem('Settings', AppIcons.gearSix, AppIcons.gearSixFill),
  ];

  void _go(int i) {
    if (i == shell.currentIndex) {
      // Tapping the open tab goes back to its first page.
      shell.goBranch(i, initialLocation: true);
      return;
    }
    HapticFeedback.selectionClick();
    shell.goBranch(i);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: shell),
        Positioned(
          left: 0,
          right: 0,
          bottom: (bottom > 0 ? bottom : 16) + 4,
          child: Center(child: _FloatingNavBar(items: _items, current: shell.currentIndex, onTap: _go)),
        ),
      ]),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.items, required this.current, required this.onTap});
  final List<_NavItem> items;
  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.all(8),
      decoration: const ShapeDecoration(
        color: NavColors.bar,
        shape: StadiumBorder(),
        shadows: [
          BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10)),
          BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          _NavButton(item: items[i], selected: i == current, onTap: () => onTap(i)),
        ],
      ]),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: selected ? 18 : 14),
          decoration: ShapeDecoration(
            color: selected ? NavColors.active : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 22,
                color: selected ? NavColors.onActive : NavColors.icon,
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                Text(
                  item.label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: NavColors.onActive,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
