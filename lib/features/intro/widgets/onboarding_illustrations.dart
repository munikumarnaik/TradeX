import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/loop_builder.dart';
import '../../../core/widgets/sparkline.dart';

/// Page 1 – a live chart card orbited by floating ticker chips.
class LiveMarketIllustration extends StatelessWidget {
  const LiveMarketIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      duration: const Duration(seconds: 6),
      builder: (context, t) {
        final angle = t * 2 * math.pi;
        final data = [
          for (var i = 0; i < 36; i++)
            (100000 +
                    i * 700 +
                    math.sin(i * 0.5 + angle) * 5200 +
                    math.sin(i * 0.23 + angle * 2) * 2600)
                .round(),
        ];
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: 270,
              height: 190,
              child: GlassCard(
                radius: 28,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('RELIANCE', style: AppText.caption),
                    const SizedBox(height: 2),
                    const Text(
                      '₹2,950.00',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                    Expanded(
                      child: Sparkline(
                        data: data,
                        color: AppColors.gain,
                        version: (t * 1000).round(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _floating(angle, 0, const Offset(-118, -104),
                const _TickerChip('TCS', '+1.24%', true)),
            _floating(angle, 2, const Offset(112, -52),
                const _TickerChip('INFY', '-0.42%', false)),
            _floating(angle, 4, const Offset(-96, 112),
                const _TickerChip('HDFCBANK', '+0.87%', true)),
          ],
        );
      },
    );
  }

  Widget _floating(double angle, double phase, Offset base, Widget child) {
    return Transform.translate(
      offset: base + Offset(0, math.sin(angle + phase) * 8),
      child: child,
    );
  }
}

class _TickerChip extends StatelessWidget {
  const _TickerChip(this.symbol, this.change, this.positive);

  final String symbol;
  final String change;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? AppColors.gain : AppColors.loss;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 18)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(symbol, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          const SizedBox(width: 8),
          Icon(positive ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
              color: color, size: 20),
          Text(change, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Page 2 – a miniature order ticket with a pulsing Buy button and a
/// bobbing confirmation badge.
class TradeIllustration extends StatelessWidget {
  const TradeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      duration: const Duration(seconds: 3),
      builder: (context, t) {
        final wave = math.sin(t * 2 * math.pi);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: 260,
              child: GlassCard(
                radius: 28,
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: AppColors.buyGradient,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Text('BUY',
                                  style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                            ),
                          ),
                          const Expanded(
                            child: Center(
                              child: Text('SELL',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                    color: AppColors.textSecondary,
                                  )),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Quantity', style: AppText.caption),
                    const Text('10',
                        style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Order value  ₹29,500.00', style: AppText.caption),
                    const SizedBox(height: 18),
                    Transform.scale(
                      scale: 1 + 0.025 * wave,
                      child: Container(
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppColors.buyGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gain.withValues(alpha: 0.3 + 0.15 * wave),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Text('Buy 10 RELIANCE',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -26 + wave * 6,
              right: -10,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceHigh,
                  border: Border.all(color: AppColors.gain, width: 2),
                  boxShadow: [
                    BoxShadow(color: AppColors.gain.withValues(alpha: 0.4), blurRadius: 22),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: AppColors.gain, size: 32),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Page 3 – a rotating allocation ring around the virtual-cash balance.
class PortfolioIllustration extends StatelessWidget {
  const PortfolioIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      duration: const Duration(seconds: 8),
      builder: (context, t) {
        final angle = t * 2 * math.pi;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: 250,
              height: 250,
              child: CustomPaint(painter: _RingPainter(angle)),
            ),
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Virtual cash', style: AppText.caption),
                SizedBox(height: 2),
                Text('₹10,00,000',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ],
            ),
            Transform.translate(
              offset: Offset(96, -112 + math.sin(angle * 2) * 6),
              child: const _TickerChip('P&L', '+4.2%', true),
            ),
          ],
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.rotation);

  final double rotation;

  static const _segments = [
    (0.38, AppColors.accent),
    (0.27, AppColors.accentAlt),
    (0.21, AppColors.gain),
    (0.14, Color(0xFFFFB84D)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - 16,
    );
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..color = Colors.white.withValues(alpha: 0.05),
    );
    var start = rotation * 0.5 - math.pi / 2;
    const gap = 0.07;
    for (final (fraction, color) in _segments) {
      final sweep = fraction * 2 * math.pi - gap;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
      start += fraction * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.rotation != rotation;
}
