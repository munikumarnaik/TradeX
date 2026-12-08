import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/change_label.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/price_flash.dart';
import '../../../core/widgets/quote_builder.dart';
import '../../../core/widgets/sparkline.dart';
import '../../../core/widgets/symbol_avatar.dart';
import '../../../data/market/market_feed.dart';
import '../../../data/market/stock_catalog.dart';

/// One stock in a watchlist: symbol, last price, change and change %.
/// Price data is bound by [symbol] through [QuoteBuilder], never by index.
class WatchlistRow extends StatelessWidget {
  const WatchlistRow({
    super.key,
    required this.symbol,
    required this.heroTag,
    required this.onTap,
    this.dragHandle,
  });

  final String symbol;
  final Object heroTag;
  final VoidCallback onTap;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    final stock = StockCatalog.bySymbol(symbol);
    final feed = context.read<MarketFeed>();

    return GlassCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          SymbolAvatar(symbol: symbol, heroTag: heroTag),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  symbol,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  stock.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          QuoteBuilder(
            symbol: symbol,
            builder: (context, quote, _) {
              final color = quote.change.isZero
                  ? AppColors.accentAlt
                  : AppColors.forSign(quote.change.sign);
              return Row(
                children: [
                  SizedBox(
                    width: 54,
                    height: 34,
                    child: Sparkline(
                      data: feed.historyOf(symbol),
                      color: color,
                      version: quote.price.paise,
                      strokeWidth: 1.6,
                      showDot: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PriceFlash(
                        price: quote.price,
                        child: Text(quote.price.format(), style: AppText.price),
                      ),
                      ChangeLabel(change: quote.change, percent: quote.changePercent),
                    ],
                  ),
                ],
              );
            },
          ),
          dragHandle ?? const SizedBox(width: 12),
        ],
      ),
    );
  }
}
