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
  testWidgets('watchlist → ticket validation → buy → confirmation → holdings',
      (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_done_v1': true});
    final prefs = await SharedPreferences.getInstance();
    final feed = MarketFeed(stocks: StockCatalog.all, ticksPerSecondPerStock: 0);

    await tester.pumpWidget(TradeXApp(
      showSplash: false,
      settings: SettingsRepository(prefs),
      feed: feed,
      watchlists: WatchlistController(WatchlistRepository(prefs)),
      portfolio: PortfolioController(
        repository: PortfolioRepository(prefs),
        feed: feed,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Favourites · 5'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Order ticket'), findsOneWidget);
    expect(find.text('Buy RELIANCE'), findsOneWidget);

    final field = find.byType(TextField);
    for (final (input, error) in [
      ('0', 'Quantity must be at least 1'),
      ('-4', 'Quantity must be at least 1'),
      ('1.5', 'Quantity must be a whole number'),
      ('999', 'Insufficient balance'),
    ]) {
      await tester.enterText(field, input);
      await tester.pump();
      expect(find.textContaining(error), findsOneWidget, reason: input);
    }

    await tester.enterText(field, '2');
    await tester.pump();
    final cta = find.text('Buy 2 RELIANCE · ₹5,900.00');
    expect(cta, findsOneWidget);
    await tester.tap(cta);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Order executed'), findsOneWidget);
    expect(find.text('₹9,94,100.00'), findsOneWidget);

    await tester.tap(find.text('View holdings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Current value'), findsOneWidget);
    expect(find.text('2 shares'), findsOneWidget);
    expect(find.text('₹5,900.00'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
  });
}
