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

  /// Direction applied the first time a field is chosen.
  bool get defaultAscending => this == symbol;
}

/// Orders the holdings and publishes portfolio totals.
///
/// Price ticks never rebuild the list: each row and the summary listen to
/// quote notifiers directly. This view model only *re-sorts* – throttled to
/// [resortInterval] so rows don't jump on every tick – and notifies when the
/// resulting order (or the set of holdings) actually changed.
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
  bool _ascending = false; // Default: P&L descending.
  List<Holding> _sorted = const [];
  Listenable _quotes = Listenable.merge(const []);
  Timer? _resortTimer;

  HoldingSortField get sortField => _field;
  bool get ascending => _ascending;

  /// Holdings in display order.
  List<Holding> get holdings => _sorted;

  /// Fires on every tick of any held stock. Drives the summary header.
  Listenable get quotes => _quotes;

  /// Live valuations in display order; the single source for both the rows'
  /// numbers and the totals.
  List<HoldingValuation> valuations() => [for (final h in _sorted) _valuation(h)];

  PortfolioSummary summary() => PortfolioSummary.of(valuations());

  HoldingValuation _valuation(Holding h) =>
      h.valueAt(_feed.latest(h.symbol).price);

  /// Choosing the active field again flips the direction.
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
    if (_field == HoldingSortField.symbol) return; // Price-independent order.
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
      // Tie-break on symbol so equal values never flicker between orders.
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
