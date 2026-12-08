import 'package:flutter/material.dart';

import '../money.dart';
import '../theme/app_theme.dart';

class PriceFlash extends StatefulWidget {
  const PriceFlash({
    super.key,
    required this.price,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  final Money price;
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsets padding;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  Color _flashColor = AppColors.gain;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.price == oldWidget.price) return;
    _flashColor = widget.price > oldWidget.price ? AppColors.gain : AppColors.loss;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: Padding(padding: widget.padding, child: widget.child),
      builder: (context, child) {
        final strength = Curves.easeOut.transform(1 - _controller.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            color: _flashColor.withValues(alpha: 0.28 * strength),
          ),
          child: child,
        );
      },
    );
  }
}
