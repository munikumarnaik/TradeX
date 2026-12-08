import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../application/portfolio_controller.dart';
import '../../application/shell_controller.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/screen_header.dart';
import '../../domain/order.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<PortfolioController>();
    final orders = portfolio.orders;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        ScreenHeader(
          title: 'Orders',
          subtitle: Text(
            'Wallet ${portfolio.balance.format()}',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
        ),
        Expanded(
          child: orders.isEmpty
              ? Padding(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  child: EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No orders yet',
                    message: 'Executed orders will be listed here. '
                        'You start with ${portfolio.balance.format()} to trade.',
                    actionLabel: 'Explore the market',
                    onAction: () => context.read<ShellController>().select(AppTab.market),
                  ),
                )
              : ListView.separated(
                  key: const PageStorageKey('orders-list'),
                  padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 24),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _OrderTile(order: orders[index])
                      .animate(key: ValueKey(orders[index].id))
                      .fadeIn(delay: (50 * index.clamp(0, 8)).ms, duration: 380.ms)
                      .slideX(begin: 0.08, curve: Curves.easeOutCubic),
                ),
        ),
      ],
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? AppColors.gain : AppColors.loss;
    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: AppColors.sideGradient(isBuy),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 14)],
            ),
            child: Icon(
              isBuy ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      order.symbol,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.side.label.toUpperCase(),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatQuantity(order.quantity)} × ${order.price.format()}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(order.value.format(), style: AppText.price),
              const SizedBox(height: 3),
              Text(formatOrderTime(order.timestamp), style: AppText.caption.copyWith(fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
