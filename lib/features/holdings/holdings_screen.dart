import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../application/portfolio_controller.dart';
import '../../application/shell_controller.dart';
import '../../core/money.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/market/market_feed.dart';
import '../../domain/order.dart';
import '../ticket/order_ticket_screen.dart';
import 'holdings_view_model.dart';
import 'widgets/holding_row.dart';
import 'widgets/portfolio_summary_card.dart';

class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HoldingsViewModel(
        context.read<PortfolioController>(),
        context.read<MarketFeed>(),
      ),
      child: const _HoldingsView(),
    );
  }
}

class _HoldingsView extends StatelessWidget {
  const _HoldingsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HoldingsViewModel>();
    final balance = context.select<PortfolioController, Money>((p) => p.balance);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    if (vm.holdings.isEmpty) {
      return Column(
        children: [
          const ScreenHeader(title: 'Holdings'),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: EmptyState(
                icon: Icons.pie_chart_outline_rounded,
                title: 'No holdings yet',
                message: 'Stocks you buy will show up here with live profit and loss.',
                actionLabel: 'Explore the market',
                onAction: () => context.read<ShellController>().select(AppTab.market),
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      key: const PageStorageKey('holdings-scroll'),
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: 'Holdings',
            subtitle: Text(
              '${vm.holdings.length} ${vm.holdings.length == 1 ? 'position' : 'positions'} · live P&L',
              style: AppText.caption.copyWith(fontSize: 13),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            // Only this subtree listens to ticks; the list below does not
            // rebuild.
            child: ListenableBuilder(
              listenable: vm.quotes,
              builder: (context, _) => PortfolioSummaryCard(
                valuations: vm.valuations(),
                balance: balance,
              ),
            ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.05),
          ),
        ),
        SliverToBoxAdapter(child: _SortBar(vm: vm)),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 24),
          sliver: SliverToBoxAdapter(child: _HoldingsList(vm: vm)),
        ),
      ],
    );
  }
}

/// Rows are absolutely positioned at `index × slot`, so when P&L order
/// changes each row glides to its new slot instead of snapping.
class _HoldingsList extends StatelessWidget {
  const _HoldingsList({required this.vm});

  final HoldingsViewModel vm;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final rowHeight = HoldingRow.heightFor(context);
    final slot = rowHeight + _gap;
    final holdings = vm.holdings;

    return SizedBox(
      height: holdings.length * slot - _gap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < holdings.length; i++)
            AnimatedPositioned(
              key: ValueKey(holdings[i].symbol),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              top: i * slot,
              left: 0,
              right: 0,
              height: rowHeight,
              child: HoldingRow(
                holding: holdings[i],
                heroTag: 'hd-${holdings[i].symbol}',
                onTap: () => openOrderTicket(
                  context,
                  holdings[i].symbol,
                  side: OrderSide.sell,
                  heroTag: 'hd-${holdings[i].symbol}',
                ),
              )
                  .animate()
                  .fadeIn(delay: (60 * i.clamp(0, 8)).ms, duration: 400.ms)
                  .slideY(begin: 0.1, curve: Curves.easeOutCubic),
            ),
        ],
      ),
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.vm});

  final HoldingsViewModel vm;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          const Center(
            child: Padding(
              padding: EdgeInsets.only(right: 12, left: 4),
              child: Text('Sort by', style: AppText.caption),
            ),
          ),
          for (final field in HoldingSortField.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _SortPill(
                label: field.label,
                selected: vm.sortField == field,
                ascending: vm.ascending,
                onTap: () => vm.sortBy(field),
              ),
            ),
        ],
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
    required this.label,
    required this.selected,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: selected ? AppColors.brandGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withValues(alpha: 0.09),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: AnimatedRotation(
                        turns: ascending ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: const Icon(
                          Icons.arrow_downward_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
