import 'package:flutter/material.dart';

import 'pressable.dart';

/// Frosted-looking surface: a faint top-lit gradient with a hairline border.
/// (No backdrop blur on purpose – these cards update live, and blur per card
/// would cost frames.)
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  /// Optional colour wash (e.g. green/red for a moving stock).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (tint ?? Colors.white).withValues(alpha: tint == null ? 0.075 : 0.14),
            Colors.white.withValues(alpha: 0.025),
          ],
        ),
      ),
      child: child,
    );
    return Pressable(onTap: onTap, child: card);
  }
}
