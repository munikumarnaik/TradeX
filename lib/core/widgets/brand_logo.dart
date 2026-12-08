import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The TradeX mark: a gradient tile with an "X" whose rising stroke ends in
/// an arrow head.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: AppColors.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.5),
            blurRadius: size * 0.5,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: CustomPaint(painter: _MarkPainter()),
    );
  }
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.11;

    final falling = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s * 0.3, s * 0.3), Offset(s * 0.7, s * 0.7), falling);

    final rising = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(Offset(s * 0.3, s * 0.7), Offset(s * 0.7, s * 0.3), rising);
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.5, s * 0.3)
        ..lineTo(s * 0.7, s * 0.3)
        ..lineTo(s * 0.7, s * 0.5),
      rising,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// "Trade" in white followed by a gradient "X".
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 34});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: Colors.white,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Trade', style: style),
        ShaderMask(
          shaderCallback: (rect) => AppColors.brandGradient.createShader(rect),
          child: Text('X', style: style),
        ),
      ],
    );
  }
}
