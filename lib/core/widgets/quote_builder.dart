import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/market/market_feed.dart';
import '../../domain/quote.dart';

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
