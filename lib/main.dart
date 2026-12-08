import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'application/portfolio_controller.dart';
import 'application/watchlist_controller.dart';
import 'data/market/market_feed.dart';
import 'data/market/stock_catalog.dart';
import 'data/repositories/portfolio_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/watchlist_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  final prefs = await SharedPreferences.getInstance();
  final feed = MarketFeed(stocks: StockCatalog.all);

  runApp(TradeXApp(
    settings: SettingsRepository(prefs),
    feed: feed,
    watchlists: WatchlistController(WatchlistRepository(prefs)),
    portfolio: PortfolioController(
      repository: PortfolioRepository(prefs),
      feed: feed,
    ),
  ));
}
