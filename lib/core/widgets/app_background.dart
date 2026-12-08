import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The app-wide backdrop: near-black with soft aurora glows. The glows sit in
/// their own [RepaintBoundary], so they are painted once and cached while
/// content above them animates.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: _Aurora()),
        child,
      ],
    );
  }
}

class _Aurora extends StatelessWidget {
  const _Aurora();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        _glow(top: -170, left: -120, size: 460, color: AppColors.accent, alpha: 0.34),
        _glow(top: 180, right: -190, size: 440, color: AppColors.accentAlt, alpha: 0.16),
        _glow(bottom: -220, left: -140, size: 460, color: AppColors.gain, alpha: 0.09),
      ],
    );
  }

  Widget _glow({
    double? top,
    double? left,
    double? right,
    double? bottom,
    required double size,
    required Color color,
    required double alpha,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Transparent scaffold on top of [AppBackground] for pushed routes.
class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.body, this.bottom});

  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: body,
        bottomNavigationBar: bottom,
      ),
    );
  }
}
