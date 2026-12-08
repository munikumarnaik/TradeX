import 'package:flutter/foundation.dart';

enum AppTab { watchlist, market, holdings, orders }

/// Which bottom-navigation tab is showing. Lives outside the widget tree so
/// any screen (e.g. the order confirmation) can switch tabs.
class ShellController extends ChangeNotifier {
  AppTab _tab = AppTab.watchlist;

  AppTab get tab => _tab;

  void select(AppTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }
}
