import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/application/portfolio_controller.dart';
import 'package:trading_app/application/watchlist_controller.dart';
import 'package:trading_app/data/market/market_feed.dart';
import 'package:trading_app/data/market/stock_catalog.dart';
import 'package:trading_app/data/repositories/portfolio_repository.dart';
import 'package:trading_app/data/repositories/settings_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';

void main() {
  testWidgets('first launch: splash → onboarding → app, shown only once',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final feed = MarketFeed(stocks: StockCatalog.all, ticksPerSecondPerStock: 0);

    await tester.pumpWidget(TradeXApp(
      settings: SettingsRepository(prefs),
      feed: feed,
      watchlists: WatchlistController(WatchlistRepository(prefs)),
      portfolio: PortfolioController(repository: PortfolioRepository(prefs), feed: feed),
    ));

    // Splash.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Trade smarter. Feel the market.'), findsOneWidget);

    // Onboarding after the splash.
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Markets,'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Trade in'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('TradeX'), findsOneWidget);
    expect(SettingsRepository(prefs).hasCompletedOnboarding, isTrue);

    await tester.pumpWidget(const SizedBox());
  });
}
