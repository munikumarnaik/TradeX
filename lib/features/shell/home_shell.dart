import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/shell_controller.dart';
import '../../core/widgets/app_background.dart';
import '../holdings/holdings_screen.dart';
import '../market/market_screen.dart';
import '../orders/orders_screen.dart';
import '../watchlist/watchlist_screen.dart';
import 'floating_nav_bar.dart';

/// App frame: aurora backdrop, the visible tab, and the floating dock.
/// Only the visible tab is built, so hidden tabs never spend frames on ticks;
/// scroll positions survive via PageStorage.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _items = [
    NavItemData(Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Watchlist'),
    NavItemData(Icons.candlestick_chart_outlined, Icons.candlestick_chart_rounded, 'Market'),
    NavItemData(Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, 'Holdings'),
    NavItemData(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Orders'),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(shell.tab),
            child: switch (shell.tab) {
              AppTab.watchlist => const WatchlistScreen(),
              AppTab.market => const MarketScreen(),
              AppTab.holdings => const HoldingsScreen(),
              AppTab.orders => const OrdersScreen(),
            },
          ),
        ),
        bottomNavigationBar: FloatingNavBar(
          items: _items,
          selectedIndex: shell.tab.index,
          onSelected: (i) => shell.select(AppTab.values[i]),
        ),
      ),
    );
  }
}
