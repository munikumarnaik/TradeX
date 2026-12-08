import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/price_flash.dart';
import '../../../core/widgets/quote_builder.dart';
import '../../../core/widgets/sparkline.dart';
import '../../../core/widgets/symbol_avatar.dart';
import '../../../data/market/market_feed.dart';
import '../../../domain/holding.dart';

/// A holding with live LTP and P&L. Only the quote-dependent part listens to
/// the feed, so a tick repaints this one card and nothing else.
///
/// Has a fixed height (see [heightFor]) so the list can animate rows to their
/// new positions when the sort order changes.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.heroTag,
    required this.onTap,
  });

  final Holding holding;
  final Object heroTag;
  final VoidCallback onTap;

  static const baseHeight = 152.0;

  /// Row height scaled for the user's text size setting.
  static double heightFor(BuildContext context) =>
      baseHeight * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35);

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeed>();
    return RepaintBoundary(
      child: QuoteBuilder(
        symbol: holding.symbol,
        builder: (context, quote, _) {
          final v = holding.valueAt(quote.price);
          final pnlColor = AppColors.forSign(v.pnl.sign);
          return GlassCard(
            radius: 26,
            padding: const EdgeInsets.all(16),
            onTap: onTap,
            tint: v.pnl.isZero ? null : pnlColor,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    SymbolAvatar(symbol: holding.symbol, heroTag: heroTag),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            holding.symbol,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatQuantity(holding.quantity)} '
                            '${holding.quantity == 1 ? 'share' : 'shares'}',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      height: 30,
                      child: Sparkline(
                        data: feed.historyOf(holding.symbol),
                        color: pnlColor == AppColors.textSecondary
                            ? AppColors.accentAlt
                            : pnlColor,
                        version: quote.price.paise,
                        strokeWidth: 1.5,
                        showDot: false,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          v.pnl.format(signed: true),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: pnlColor,
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatPercent(v.pnlPercent),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pnlColor,
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(color: Colors.white.withValues(alpha: 0.08)),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Stat('Avg cost', Text(holding.averageCost.format(), style: _statStyle)),
                    _Stat(
                      'LTP',
                      PriceFlash(
                        price: quote.price,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        borderRadius: BorderRadius.circular(6),
                        child: Text(quote.price.format(), style: _statStyle),
                      ),
                    ),
                    _Stat(
                      'Current',
                      Text(v.currentValue.format(), style: _statStyle),
                      alignEnd: true,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

const _statStyle = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w700,
  fontFeatures: AppText.tabular,
);

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.alignEnd = false});

  final String label;
  final Widget value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment:
            alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 4),
          value,
        ],
      ),
    );
  }
}
