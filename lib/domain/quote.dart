import 'package:flutter/foundation.dart';

import '../core/money.dart';

enum PriceMove { up, down, flat }

/// An immutable snapshot of one stock's market data.
@immutable
class Quote {
  const Quote({
    required this.symbol,
    required this.price,
    required this.previousClose,
    this.move = PriceMove.flat,
  });

  final String symbol;

  /// Last traded price.
  final Money price;
  final Money previousClose;

  /// Direction of the most recent tick.
  final PriceMove move;

  Money get change => price - previousClose;
  double get changePercent => change.percentOf(previousClose);

  Quote ticked(Money newPrice) => Quote(
        symbol: symbol,
        price: newPrice,
        previousClose: previousClose,
        move: newPrice > price
            ? PriceMove.up
            : newPrice < price
                ? PriceMove.down
                : PriceMove.flat,
      );
}
