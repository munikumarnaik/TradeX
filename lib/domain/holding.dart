import 'package:flutter/foundation.dart';

import '../core/money.dart';

/// A position in one stock. Cost is tracked as the exact total [invested]
/// amount; the average cost is derived, so repeated buys never accumulate
/// rounding error.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  }) : assert(quantity > 0);

  final String symbol;
  final int quantity;
  final Money invested;

  Money get averageCost => invested.dividedBy(quantity);

  Holding bought(int quantity, Money value) => Holding(
        symbol: symbol,
        quantity: this.quantity + quantity,
        invested: invested + value,
      );

  /// Returns the reduced holding, or `null` when nothing is left.
  /// The cost basis shrinks proportionally, keeping average cost stable.
  Holding? sold(int quantity) {
    final remaining = this.quantity - quantity;
    if (remaining <= 0) return null;
    return Holding(
      symbol: symbol,
      quantity: remaining,
      invested: invested - invested.scaled(quantity, this.quantity),
    );
  }

  HoldingValuation valueAt(Money ltp) => HoldingValuation(this, ltp);

  Map<String, Object?> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'invested': invested.paise,
      };

  factory Holding.fromJson(Map<String, Object?> json) => Holding(
        symbol: json['symbol']! as String,
        quantity: json['quantity']! as int,
        invested: Money.fromPaise(json['invested']! as int),
      );
}

/// A [Holding] marked to a given last traded price.
@immutable
class HoldingValuation {
  const HoldingValuation(this.holding, this.ltp);

  final Holding holding;
  final Money ltp;

  String get symbol => holding.symbol;
  Money get invested => holding.invested;
  Money get currentValue => ltp.times(holding.quantity);
  Money get pnl => currentValue - invested;
  double get pnlPercent => pnl.percentOf(invested);
}

/// Portfolio-level totals. Built from the very same valuations that rows
/// display, so the header always equals the sum of the rows.
@immutable
class PortfolioSummary {
  const PortfolioSummary({required this.invested, required this.currentValue});

  factory PortfolioSummary.of(Iterable<HoldingValuation> valuations) {
    var invested = Money.zero;
    var current = Money.zero;
    for (final v in valuations) {
      invested += v.invested;
      current += v.currentValue;
    }
    return PortfolioSummary(invested: invested, currentValue: current);
  }

  final Money invested;
  final Money currentValue;

  Money get pnl => currentValue - invested;
  double get pnlPercent => pnl.percentOf(invested);
}
