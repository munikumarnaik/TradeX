import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/portfolio_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/market/market_feed.dart';
import '../../data/market/stock_catalog.dart';

/// Debug settings: mock-feed tick rate and account reset.
Future<void> showTickRateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => const _TickRateSheet(),
  );
}

class _TickRateSheet extends StatelessWidget {
  const _TickRateSheet();

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeed>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: ValueListenableBuilder<int>(
          valueListenable: feed.tickRate,
          builder: (context, rate, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Feed speed',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                    ),
                  ),
                  GlassIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$rate ticks / second / stock  ·  '
                '${rate * StockCatalog.all.length} ticks / second overall',
                style: AppText.caption.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  for (final preset in MarketFeed.tickRatePresets) ...[
                    Expanded(child: _RateChip(
                      label: '$preset/s',
                      stress: preset >= 10,
                      selected: rate == preset,
                      onTap: () => feed.tickRate.value = preset,
                    )),
                    if (preset != MarketFeed.tickRatePresets.last) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '10/s and above are stress levels (100+ ticks/s overall).',
                style: AppText.caption,
              ),
              const SizedBox(height: 22),
              const Divider(),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.loss.withValues(alpha: 0.14),
                  ),
                  child: const Icon(Icons.restart_alt_rounded, color: AppColors.loss),
                ),
                title: const Text(
                  'Reset demo account',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Restores ₹10,00,000 and clears holdings and orders',
                  style: AppText.caption,
                ),
                onTap: () => _confirmReset(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final portfolio = context.read<PortfolioController>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset demo account?'),
        content: const Text(
          'Your wallet balance, holdings and order history will be erased.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.loss,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await portfolio.reset();
    if (context.mounted) Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Demo account reset')));
  }
}

class _RateChip extends StatelessWidget {
  const _RateChip({
    required this.label,
    required this.stress,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool stress;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = stress ? AppColors.loss : AppColors.accent;
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? color.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.09),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
