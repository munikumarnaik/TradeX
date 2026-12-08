import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/application/portfolio_controller.dart';
import 'package:trading_app/application/watchlist_controller.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/market/market_feed.dart';
import 'package:trading_app/data/market/stock_catalog.dart';
import 'package:trading_app/data/repositories/portfolio_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/domain/order.dart';

Future<SharedPreferences> _prefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MarketFeed', () {
    test('serves one shared notifier per symbol and exposes all 10 stocks', () {
      final feed = MarketFeed(stocks: StockCatalog.all);
      expect(StockCatalog.all.length, 10);
      expect(identical(feed.quoteOf('TCS'), feed.quoteOf('TCS')), isTrue);
      expect(() => feed.quoteOf('NOPE'), throwsArgumentError);
      feed.dispose();
    });

    test('prices stay on the 5-paise grid inside the ±10% circuit band', () async {
      final feed = MarketFeed(
        stocks: StockCatalog.all,
        ticksPerSecondPerStock: 20,
        random: Random(7),
      )..start();
      await Future<void>.delayed(const Duration(seconds: 2));
      feed.stop();

      for (final stock in StockCatalog.all) {
        final q = feed.latest(stock.symbol);
        expect(q.price.paise % 5, 0, reason: stock.symbol);
        expect(q.price.paise, inInclusiveRange(
          (stock.basePrice.paise * 0.9).floor(),
          (stock.basePrice.paise * 1.1).ceil(),
        ));
      }
      // 200 ticks/s requested; allow generous slack for CI timing.
      expect(feed.measuredTicksPerSecond.value, greaterThan(50));
      feed.dispose();
    });
  });

  group('PortfolioController', () {
    late MarketFeed feed;
    late PortfolioRepository repo;

    PortfolioController build() =>
        PortfolioController(repository: repo, feed: feed);

    setUp(() async {
      feed = MarketFeed(stocks: StockCatalog.all); // not started: prices fixed
      repo = PortfolioRepository(await _prefs());
    });

    tearDown(() => feed.dispose());

    test('buy deducts qty × LTP exactly and creates a holding', () {
      final p = build();
      final result = p.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 7);
      expect(result.isSuccess, isTrue);
      expect(p.balance, PortfolioController.initialBalance - const Money.rupees(4100).times(7));
      expect(p.holdingOf('TCS')!.quantity, 7);
    });

    test('second buy at a different price updates average cost', () {
      final p = build();
      p.placeOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10); // @465
      feed.debugSetPrice('ITC', const Money.rupees(475));
      p.placeOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10); // @475
      final h = p.holdingOf('ITC')!;
      expect(h.quantity, 20);
      expect(h.averageCost, const Money.rupees(470));
    });

    test('blocks oversized buys and oversized sells without side effects', () {
      final p = build();
      final tooBig = p.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 100000);
      expect(tooBig.isSuccess, isFalse);
      expect(p.balance, PortfolioController.initialBalance);

      p.placeOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 5);
      final oversell = p.placeOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 6);
      expect(oversell.error, 'You hold only 5 SBIN shares');
      expect(p.heldQuantity('SBIN'), 5);
      expect(p.orders.length, 1);
    });

    test('selling everything removes the holding and credits the wallet', () {
      final p = build();
      p.placeOrder(symbol: 'LT', side: OrderSide.buy, quantity: 3);
      p.placeOrder(symbol: 'LT', side: OrderSide.sell, quantity: 3);
      expect(p.holdingOf('LT'), isNull);
      expect(p.balance, PortfolioController.initialBalance);
      expect(p.orders.length, 2);
    });

    test('state survives a restart', () async {
      final p = build();
      p.placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 4);
      await Future<void>.delayed(Duration.zero);

      final restored = build();
      expect(restored.balance, p.balance);
      expect(restored.holdingOf('INFY')!.quantity, 4);
      expect(restored.orders.single.symbol, 'INFY');
    });
  });

  group('WatchlistController', () {
    late SharedPreferences prefs;
    late WatchlistController c;

    setUp(() async {
      prefs = await _prefs();
      c = WatchlistController(WatchlistRepository(prefs));
    });

    test('creates, renames and deletes with validation', () {
      expect(c.create('  '), isNotNull);
      expect(c.create('favourites'), isNotNull, reason: 'duplicate, case-insensitive');
      expect(c.create('Long term'), isNull);
      expect(c.selected!.name, 'Long term');

      final id = c.selected!.id;
      expect(c.rename(id, 'Banking'), isNotNull);
      expect(c.rename(id, 'Long term'), isNull, reason: 'own name is allowed');
      c.delete(id);
      expect(c.watchlists.any((w) => w.id == id), isFalse);
      expect(c.selected, isNotNull);
    });

    test('reorders, removes, undoes and persists', () async {
      final id = c.selected!.id;
      final before = [...c.selected!.symbols];

      c.reorder(id, 0, 3); // move first item before index 3 → lands at index 2
      expect(c.selected!.symbols[2], before.first);

      final removed = c.selected!.symbols[1];
      final index = c.removeSymbol(id, removed)!;
      expect(c.contains(id, removed), isFalse);
      c.insertSymbol(id, removed, index);
      expect(c.selected!.symbols[1], removed);

      c.removeSymbol(id, removed);
      await Future<void>.delayed(Duration.zero);
      final restored = WatchlistController(WatchlistRepository(prefs));
      expect(restored.watchlists.first.symbols.contains(removed), isFalse);
      expect(restored.watchlists.first.symbols.length, before.length - 1);
    });

    test('same stock in two watchlists is allowed', () {
      final all = c.watchlists;
      expect(all[0].symbols.toSet().intersection(all[1].symbols.toSet()), isNotEmpty);
    });
  });
}
