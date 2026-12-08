import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../application/portfolio_controller.dart';
import '../../application/shell_controller.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../domain/order.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  void _backToApp(BuildContext context, {AppTab? tab}) {
    if (tab != null) context.read<ShellController>().select(tab);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? AppColors.gain : AppColors.loss;
    final balance = context.watch<PortfolioController>().balance;

    final rows = <(String, String, Color?, bool)>[
      ('Order ID', order.id, null, false),
      ('Side', order.side.label.toUpperCase(), color, false),
      ('Quantity', formatQuantity(order.quantity), null, false),
      ('Executed price', order.price.format(), null, false),
      ('Total value', order.value.format(), null, true),
      ('Time', formatOrderTime(order.timestamp), null, false),
      ('Wallet balance', balance.format(), null, false),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToApp(context);
      },
      child: AppScaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      const SizedBox(height: 36),
                      Center(child: _SuccessBadge(color: color)),
                      const SizedBox(height: 24),
                      const Text(
                        'Order executed',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.3),
                      const SizedBox(height: 8),
                      Text(
                        '${isBuy ? 'Bought' : 'Sold'} '
                        '${formatQuantity(order.quantity)} × ${order.symbol}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 16),
                      ).animate().fadeIn(delay: 620.ms),
                      const SizedBox(height: 28),
                      GlassCard(
                        radius: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        child: Column(
                          children: [
                            for (var i = 0; i < rows.length; i++)
                              _DetailRow(
                                label: rows[i].$1,
                                value: rows[i].$2,
                                color: rows[i].$3,
                                bold: rows[i].$4,
                                last: i == rows.length - 1,
                              )
                                  .animate()
                                  .fadeIn(delay: (700 + 70 * i).ms, duration: 350.ms)
                                  .slideX(begin: 0.08),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                GradientButton(
                  label: 'View holdings',
                  icon: Icons.pie_chart_rounded,
                  onPressed: () => _backToApp(context, tab: AppTab.holdings),
                ).animate().fadeIn(delay: 1200.ms).slideY(begin: 0.4),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => _backToApp(context),
                  child: const Text(
                    'Done',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                  ),
                ).animate().fadeIn(delay: 1300.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.color,
    required this.bold,
    required this.last,
  });

  final String label;
  final String value;
  final Color? color;
  final bool bold;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.07))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              fontSize: bold ? 18 : 15,
              fontFeatures: AppText.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ring that draws itself, then a checkmark that strokes in, with a soft
/// ripple radiating outward.
class _SuccessBadge extends StatefulWidget {
  const _SuccessBadge({required this.color});

  final Color color;

  @override
  State<_SuccessBadge> createState() => _SuccessBadgeState();
}

class _SuccessBadgeState extends State<_SuccessBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 180,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) =>
            CustomPaint(painter: _BadgePainter(_controller.value, widget.color)),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  _BadgePainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const radius = 54.0;

    // Ripple.
    final ripple = Curves.easeOut.transform(((t - 0.45) / 0.55).clamp(0.0, 1.0));
    if (ripple > 0) {
      canvas.drawCircle(
        center,
        radius + ripple * 34,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: (1 - ripple) * 0.5),
      );
    }

    // Filled disc fades in with the ring.
    final fill = Curves.easeOut.transform((t / 0.5).clamp(0.0, 1.0));
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.35 * fill), color.withValues(alpha: 0.06 * fill)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Ring sweep.
    final sweep = Curves.easeInOut.transform((t / 0.55).clamp(0.0, 1.0));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    // Check stroke.
    final draw = Curves.easeOut.transform(((t - 0.45) / 0.4).clamp(0.0, 1.0));
    if (draw > 0) {
      final check = Path()
        ..moveTo(center.dx - 20, center.dy + 2)
        ..lineTo(center.dx - 6, center.dy + 16)
        ..lineTo(center.dx + 22, center.dy - 14);
      final metric = check.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * draw),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.t != t || old.color != color;
}
