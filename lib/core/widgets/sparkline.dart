import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Smooth area chart of recent prices. [data] is the feed's live history list;
/// [version] (e.g. the latest price) tells the painter when to repaint.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.data,
    required this.color,
    required this.version,
    this.strokeWidth = 2,
    this.showDot = true,
  });

  final List<int> data;
  final Color color;
  final int version;
  final double strokeWidth;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _SparklinePainter(data, color, version, strokeWidth, showDot),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.data, this.color, this.version, this.strokeWidth, this.showDot);

  final List<int> data;
  final Color color;
  final int version;
  final double strokeWidth;
  final bool showDot;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2 || size.isEmpty) return;

    var lo = data.first, hi = data.first;
    for (final v in data) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    final range = (hi - lo) == 0 ? 1 : (hi - lo);
    final padY = strokeWidth + 3;
    final h = size.height - padY * 2;
    final dx = size.width / (data.length - 1);

    final points = [
      for (var i = 0; i < data.length; i++)
        Offset(i * dx, padY + h * (1 - (data[i] - lo) / range)),
    ];

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final mid = Offset(
        (points[i - 1].dx + points[i].dx) / 2,
        (points[i - 1].dy + points[i].dy) / 2,
      );
      line.quadraticBezierTo(points[i - 1].dx, points[i - 1].dy, mid.dx, mid.dy);
    }
    line.lineTo(points.last.dx, points.last.dy);

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (showDot) {
      canvas.drawCircle(points.last, strokeWidth * 3, Paint()..color = color.withValues(alpha: 0.22));
      canvas.drawCircle(points.last, strokeWidth * 1.4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.version != version || old.color != color || old.data.length != data.length;
}
