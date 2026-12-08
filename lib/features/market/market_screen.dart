import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/change_label.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/price_flash.dart';
import '../../core/widgets/quote_builder.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/sparkline.dart';
import '../../core/widgets/symbol_avatar.dart';
import '../../data/market/market_feed.dart';
import '../../data/market/stock_catalog.dart';
import '../../domain/quote.dart';
import '../../domain/stock.dart';
import '../ticket/order_ticket_screen.dart';
import 'tick_rate_sheet.dart';

/// Live market overview: a pulse card plus one card per stock. Each card
/// listens only to its own quote, so a tick repaints a single card.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return CustomScrollView(
      key: const PageStorageKey('market-scroll'),
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: 'Market',
            subtitle: const _LiveBadge(),
            actions: [
              GlassIconButton(
                icon: Icons.tune_rounded,
                tooltip: 'Feed settings',
                onPressed: () => showTickRateSheet(context),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: _MarketPulse()),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 24),
          sliver: SliverGrid.builder(
            itemCount: StockCatalog.all.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 172,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (context, index) => _MarketCard(stock: StockCatalog.all[index])
                .animate()
                .fadeIn(delay: (50 * (index % 6)).ms, duration: 400.ms)
                .scale(
                  begin: const Offset(0.94, 0.94),
                  curve: Curves.easeOutCubic,
                  duration: 450.ms,
                ),
          ),
        ),
      ],
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeed>();
    return Row(
      children: [
        const _PulsingDot(),
        const SizedBox(width: 8),
        const Text(
          'LIVE',
          style: TextStyle(
            color: AppColors.gain,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 10),
        ValueListenableBuilder<int>(
          valueListenable: feed.measuredTicksPerSecond,
          builder: (context, tps, _) => Text('$tps ticks/s', style: AppText.caption),
        ),
      ],
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 14,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 8 + 6 * _controller.value,
              height: 8 + 6 * _controller.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gain.withValues(alpha: 0.4 * (1 - _controller.value)),
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: AppColors.gain, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}

/// Breadth bar + top mover chips, driven by every quote.
class _MarketPulse extends StatelessWidget {
  const _MarketPulse();

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeed>();
    final quotes = [for (final s in StockCatalog.all) feed.quoteOf(s.symbol)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: ListenableBuilder(
        listenable: Listenable.merge(quotes),
        builder: (context, _) {
          final all = [for (final q in quotes) q.value];
          final up = all.where((q) => q.change.isPositive).length;
          final down = all.where((q) => q.change.isNegative).length;
          final flat = all.length - up - down;
          final gainer = _best(all, 1);
          final loser = _best(all, -1);
          return GlassCard(
            radius: 26,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Market breadth',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$up up · $down down${flat > 0 ? ' · $flat flat' : ''}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _BreadthBar(up: up, down: down, flat: flat),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _MoverChip(label: 'Top gainer', quote: gainer)),
                    const SizedBox(width: 10),
                    Expanded(child: _MoverChip(label: 'Top loser', quote: loser)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Quote with the greatest % move in [direction] (1 = up, -1 = down).
  static Quote _best(List<Quote> quotes, int direction) {
    return quotes.reduce(
      (a, b) => a.changePercent * direction >= b.changePercent * direction ? a : b,
    );
  }
}

class _BreadthBar extends StatelessWidget {
  const _BreadthBar({required this.up, required this.down, required this.flat});

  final int up;
  final int down;
  final int flat;

  @override
  Widget build(BuildContext context) {
    final total = (up + down + flat).clamp(1, 1 << 30);
    return LayoutBuilder(
      builder: (context, constraints) {
        double width(int count) => constraints.maxWidth * count / total;
        const duration = Duration(milliseconds: 500);
        Widget segment(int count, Color color) => AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: width(count),
              color: color,
            );
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                segment(up, AppColors.gain),
                segment(flat, AppColors.textSecondary),
                segment(down, AppColors.loss),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MoverChip extends StatelessWidget {
  const _MoverChip({required this.label, required this.quote});

  final String label;
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forSign(quote.change.sign);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption.copyWith(fontSize: 11)),
          const SizedBox(height: 3),
          Row(
            children: [
              Flexible(
                child: Text(
                  quote.symbol,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                formatPercent(quote.changePercent),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  fontFeatures: AppText.tabular,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketCard extends StatelessWidget {
  const _MarketCard({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeed>();
    final heroTag = 'mk-${stock.symbol}';
    return RepaintBoundary(
      child: QuoteBuilder(
        symbol: stock.symbol,
        builder: (context, quote, _) {
          final trend = quote.change.isZero
              ? AppColors.accentAlt
              : AppColors.forSign(quote.change.sign);
          return GlassCard(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            tint: quote.change.isZero ? null : trend,
            onTap: () => openOrderTicket(context, stock.symbol, heroTag: heroTag),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SymbolAvatar(symbol: stock.symbol, size: 32, heroTag: heroTag),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        stock.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Sparkline(
                      data: feed.historyOf(stock.symbol),
                      color: trend,
                      version: quote.price.paise,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
                PriceFlash(
                  price: quote.price,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: Text(
                    quote.price.format(),
                    style: AppText.price.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                ChangeLabel(change: quote.change, percent: quote.changePercent),
              ],
            ),
          );
        },
      ),
    );
  }
}
