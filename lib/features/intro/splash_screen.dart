import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/loop_builder.dart';

/// Brand moment shown on every launch: the mark scales in over pulsing rings,
/// the wordmark and tagline follow, and a thin loader fills along the bottom.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.duration});

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            const Spacer(flex: 5),
            SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const _PulseRings(),
                  const BrandLogo(size: 104)
                      .animate()
                      .fadeIn(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.3, 0.3),
                        duration: 900.ms,
                        curve: Curves.elasticOut,
                      ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const BrandWordmark(fontSize: 40)
                .animate()
                .fadeIn(delay: 450.ms, duration: 500.ms)
                .slideY(begin: 0.4, curve: Curves.easeOutCubic),
            const SizedBox(height: 10),
            const Text(
              'Trade smarter. Feel the market.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                letterSpacing: 0.4,
              ),
            ).animate().fadeIn(delay: 800.ms, duration: 600.ms),
            const Spacer(flex: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 56),
              child: SizedBox(
                width: 120,
                height: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Stack(
                    children: [
                      ColoredBox(
                        color: Colors.white.withValues(alpha: 0.08),
                        child: const SizedBox.expand(),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradient,
                        ),
                        child: SizedBox.expand(),
                      ).animate().scaleX(
                        alignment: Alignment.centerLeft,
                        begin: 0,
                        end: 1,
                        duration: duration,
                        curve: Curves.easeInOut,
                      ),
                    ],
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 600.ms),
          ],
        ),
      ),
    );
  }
}

class _PulseRings extends StatelessWidget {
  const _PulseRings();

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      duration: const Duration(milliseconds: 2400),
      builder: (context, t) => Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Builder(
              builder: (context) {
                final phase = (t + i / 3) % 1;
                return Opacity(
                  opacity: (1 - phase) * 0.5,
                  child: Container(
                    width: 104 + phase * 150,
                    height: 104 + phase * 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accentAlt,
                        width: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
