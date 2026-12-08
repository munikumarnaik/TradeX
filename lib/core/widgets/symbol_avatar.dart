import 'package:flutter/material.dart';

/// Round monogram for a stock; the hue is derived from the symbol so every
/// stock keeps a stable, recognisable colour. Pass [heroTag] to fly the
/// avatar between a list row and the ticket.
class SymbolAvatar extends StatelessWidget {
  const SymbolAvatar({
    super.key,
    required this.symbol,
    this.size = 44,
    this.heroTag,
  });

  final String symbol;
  final double size;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final hue = (symbol.codeUnits.fold<int>(7, (a, b) => a * 31 + b) % 360).toDouble();
    final color = HSLColor.fromAHSL(1, hue, 0.7, 0.66).toColor();
    final avatar = Material(
      type: MaterialType.transparency,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0.08)],
          ),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(
          symbol.substring(0, symbol.length < 2 ? symbol.length : 2),
          style: TextStyle(
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
    return heroTag == null ? avatar : Hero(tag: heroTag!, child: avatar);
  }
}
