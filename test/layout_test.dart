import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/application/portfolio_controller.dart';
import 'package:trading_app/application/watchlist_controller.dart';
import 'package:trading_app/data/market/market_feed.dart';
import 'package:trading_app/data/market/stock_catalog.dart';
import 'package:trading_app/data/repositories/portfolio_repository.dart';
import 'package:trading_app/data/repositories/settings_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/domain/order.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  for (final textScale in [1.0, 1.4]) {
    testWidgets('every tab lays out cleanly on a phone (text ×$textScale)',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532); // 390×844 @3x
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAllTestValues();
      });

      SharedPreferences.setMockInitialValues({'onboarding_done_v1': true});
      final prefs = await SharedPreferences.getInstance();
      final feed = MarketFeed(stocks: StockCatalog.all, ticksPerSecondPerStock: 0);
      final portfolio =
          PortfolioController(repository: PortfolioRepository(prefs), feed: feed);
      for (final stock in StockCatalog.all) {
        portfolio.placeOrder(symbol: stock.symbol, side: OrderSide.buy, quantity: 3);
      }
      feed.debugSetPrice('TCS', Money.rupees(4200));

      await tester.pumpWidget(TradeXApp(
        showSplash: false,
        settings: SettingsRepository(prefs),
        feed: feed,
        watchlists: WatchlistController(WatchlistRepository(prefs)),
        portfolio: portfolio,
      ));
      await tester.pump(const Duration(seconds: 1));

      final tabs = [
        Icons.candlestick_chart_outlined,
        Icons.pie_chart_outline_rounded,
        Icons.receipt_long_outlined,
        Icons.bookmark_border_rounded,
      ];
      for (final icon in tabs) {
        await tester.tap(find.byIcon(icon));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: 'tab $icon');
      }

      await tester.pumpWidget(const SizedBox());
    });
  }
}
