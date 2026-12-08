import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../application/portfolio_controller.dart';
import '../../data/market/market_feed.dart';
import '../../domain/holding.dart';

enum HoldingSortField {
  pnl('P&L'),
  symbol('Symbol'),
  value('Value');

  const HoldingSortField(this.label);
  final String label;

  bool get defaultAscending => this == symbol;
}

class HoldingsViewModel extends ChangeNotifier {
  HoldingsViewModel(this._portfolio, this._feed) {
    _portfolio.addListener(_onPortfolioChanged);
    _rebind();
    _sorted = _computeSorted();
  }

  static const resortInterval = Duration(milliseconds: 400);

  final PortfolioController _portfolio;
  final MarketFeed _feed;

  HoldingSortField _field = HoldingSortField.pnl;
  bool _ascending = false;
  List<Holding> _sorted = const [];
  Listenable _quotes = Listenable.merge(const []);
  Timer? _resortTimer;

  HoldingSortField get sortField => _field;
  bool get ascending => _ascending;

  List<Holding> get holdings => _sorted;

  Listenable get quotes => _quotes;

  List<HoldingValuation> valuations() => [for (final h in _sorted) _valuation(h)];

  PortfolioSummary summary() => PortfolioSummary.of(valuations());

  HoldingValuation _valuation(Holding h) =>
      h.valueAt(_feed.latest(h.symbol).price);

  void sortBy(HoldingSortField field) {
    if (field == _field) {
      _ascending = !_ascending;
    } else {
      _field = field;
      _ascending = field.defaultAscending;
    }
    _resort(force: true);
  }

  void _onPortfolioChanged() {
    _rebind();
    _resort(force: true);
  }

  void _rebind() {
    _quotes.removeListener(_onQuote);
    _quotes = Listenable.merge([
      for (final h in _portfolio.holdings) _feed.quoteOf(h.symbol),
    ])..addListener(_onQuote);
  }

  void _onQuote() {
    if (_field == HoldingSortField.symbol) return;
    _resortTimer ??= Timer(resortInterval, () {
      _resortTimer = null;
      _resort();
    });
  }

  void _resort({bool force = false}) {
    final next = _computeSorted();
    final sameOrder = next.length == _sorted.length &&
        Iterable<int>.generate(next.length).every(
          (i) => identical(next[i], _sorted[i]),
        );
    _sorted = next;
    if (force || !sameOrder) notifyListeners();
  }

  List<Holding> _computeSorted() {
    final entries = [for (final h in _portfolio.holdings) _valuation(h)];
    entries.sort((a, b) {
      final result = switch (_field) {
        HoldingSortField.pnl => a.pnl.compareTo(b.pnl),
        HoldingSortField.value => a.currentValue.compareTo(b.currentValue),
        HoldingSortField.symbol => a.symbol.compareTo(b.symbol),
      };
      final directed = _ascending ? result : -result;
      return directed != 0 ? directed : a.symbol.compareTo(b.symbol);
    });
    return [for (final e in entries) e.holding];
  }

  @override
  void dispose() {
    _resortTimer?.cancel();
    _portfolio.removeListener(_onPortfolioChanged);
    _quotes.removeListener(_onQuote);
    super.dispose();
  }
}
