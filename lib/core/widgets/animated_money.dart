import 'package:flutter/material.dart';

import '../formatters.dart';
import '../money.dart';

/// Money text that rolls smoothly to each new value.
class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText({
    super.key,
    required this.value,
    required this.style,
    this.signed = false,
    this.duration = const Duration(milliseconds: 500),
  });

  final Money value;
  final TextStyle style;
  final bool signed;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.paise.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, paise, _) => Text(
        Money.fromPaise(paise.round()).format(signed: signed),
        style: style,
      ),
    );
  }
}
