import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'application/portfolio_controller.dart';
import 'application/shell_controller.dart';
import 'application/watchlist_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/market/market_feed.dart';
import 'data/repositories/settings_repository.dart';
import 'features/intro/app_gate.dart';

class TradeXApp extends StatefulWidget {
  const TradeXApp({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required this.settings,
    this.showSplash = true,
  });

  final MarketFeed feed;
  final WatchlistController watchlists;
  final PortfolioController portfolio;
  final SettingsRepository settings;
  final bool showSplash;

  @override
  State<TradeXApp> createState() => _TradeXAppState();
}

class _TradeXAppState extends State<TradeXApp> with WidgetsBindingObserver {
  final _shell = ShellController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.feed.start();
  }

  /// Don't burn battery generating ticks nobody can see.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.feed.start();
    } else if (state == AppLifecycleState.paused) {
      widget.feed.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.feed.dispose();
    _shell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MarketFeed>.value(value: widget.feed),
        ChangeNotifierProvider<WatchlistController>.value(value: widget.watchlists),
        ChangeNotifierProvider<PortfolioController>.value(value: widget.portfolio),
        ChangeNotifierProvider<ShellController>.value(value: _shell),
      ],
      child: MaterialApp(
        title: 'TradeX',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: AppGate(settings: widget.settings, showSplash: widget.showSplash),
      ),
    );
  }
}
