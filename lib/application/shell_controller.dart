import 'package:flutter/foundation.dart';

enum AppTab { watchlist, market, holdings, orders }

class ShellController extends ChangeNotifier {
  AppTab _tab = AppTab.watchlist;

  AppTab get tab => _tab;

  void select(AppTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }
}
