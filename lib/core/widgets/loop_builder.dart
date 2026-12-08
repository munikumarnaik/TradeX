import 'package:flutter/material.dart';

/// Runs a repeating 0→1 animation and rebuilds [builder] each frame.
/// Used for ambient motion (floating chips, pulsing rings).
class LoopBuilder extends StatefulWidget {
  const LoopBuilder({
    super.key,
    required this.duration,
    required this.builder,
    this.reverse = false,
  });

  final Duration duration;
  final bool reverse;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<LoopBuilder> createState() => _LoopBuilderState();
}

class _LoopBuilderState extends State<LoopBuilder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat(reverse: widget.reverse);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => widget.builder(context, _controller.value),
      );
}
