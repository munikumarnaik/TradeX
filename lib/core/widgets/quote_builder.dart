import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/market/market_feed.dart';
import '../../domain/quote.dart';

/// Rebuilds only when the quote of [symbol] changes. The notifier is looked
/// up by symbol (never by list index), so a row always shows its own price –
/// even after reordering.
class QuoteBuilder extends StatelessWidget {
  const QuoteBuilder({
    super.key,
    required this.symbol,
    required this.builder,
    this.child,
  });

  final String symbol;
  final Widget Function(BuildContext context, Quote quote, Widget? child) builder;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Quote>(
      valueListenable: context.read<MarketFeed>().quoteOf(symbol),
      builder: builder,
      child: child,
    );
  }
}
