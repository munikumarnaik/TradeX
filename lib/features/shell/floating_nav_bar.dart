import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

class NavItemData {
  const NavItemData(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Floating glass dock. The selected destination expands into a gradient pill
/// showing its label; the others collapse to icons. Widths animate together,
/// so the pill appears to glide between tabs.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavItemData> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _barHeight = 68.0;
  static const _inset = 8.0;

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomSafe + 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: _barHeight,
              padding: const EdgeInsets.all(_inset),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: AppColors.surface.withValues(alpha: 0.72),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final selectedWidth = constraints.maxWidth * 0.40;
                  final otherWidth =
                      (constraints.maxWidth - selectedWidth) / (items.length - 1);
                  return Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        _NavButton(
                          data: items[i],
                          selected: i == selectedIndex,
                          width: i == selectedIndex ? selectedWidth : otherWidth,
                          onTap: () {
                            if (i != selectedIndex) HapticFeedback.selectionClick();
                            onSelected(i);
                          },
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.data,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final NavItemData data;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: data.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: selected ? AppColors.brandGradient : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : const [],
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    selected ? data.activeIcon : data.icon,
                    key: ValueKey(selected),
                    size: 24,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.centerLeft,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            data.label,
                            maxLines: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
