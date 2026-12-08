import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/watchlist_controller.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/change_label.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/quote_builder.dart';
import '../../../core/widgets/symbol_avatar.dart';
import '../../../data/market/stock_catalog.dart';

Future<void> showStockPicker(BuildContext context, {required String watchlistId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.86,
    ),
    builder: (_) => _StockPickerSheet(watchlistId: watchlistId),
  );
}

/// Lists the 10 available stocks; tapping a row adds / removes it instantly.
class _StockPickerSheet extends StatelessWidget {
  const _StockPickerSheet({required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WatchlistController>();
    final addedCount = StockCatalog.all
        .where((s) => controller.contains(watchlistId, s.symbol))
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add stocks',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$addedCount of ${StockCatalog.all.length} in this watchlist',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 96,
                child: GradientButton(
                  label: 'Done',
                  height: 44,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.paddingOf(context).bottom + 16,
            ),
            itemCount: StockCatalog.all.length,
            itemBuilder: (context, index) {
              final stock = StockCatalog.all[index];
              final added = controller.contains(watchlistId, stock.symbol);
              return Pressable(
                onTap: () => controller.toggleSymbol(watchlistId, stock.symbol),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: added
                        ? AppColors.accent.withValues(alpha: 0.14)
                        : Colors.white.withValues(alpha: 0.04),
                    border: Border.all(
                      color: added
                          ? AppColors.accent.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Row(
                    children: [
                      SymbolAvatar(symbol: stock.symbol),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stock.symbol,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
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
                        symbol: stock.symbol,
                        builder: (context, quote, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(quote.price.format(), style: AppText.price),
                            ChangeLabel(
                              change: quote.change,
                              percent: quote.changePercent,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: added ? AppColors.brandGradient : null,
                          border: added
                              ? null
                              : Border.all(color: AppColors.textSecondary, width: 1.5),
                        ),
                        child: AnimatedScale(
                          scale: added ? 1 : 0,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutBack,
                          child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
