import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../domain/quote.dart';
import '../../domain/stock.dart';

/// Mock market-data feed and the **single source of price data** for the app.
///
/// Every stock owns one [ValueNotifier]<[Quote]>. Widgets listen to just the
/// notifier of the symbol they display, so a tick rebuilds only the cells
/// showing that symbol – the same notifier is shared by every screen, which
/// is why two watchlists holding the same stock always agree.
///
/// Ticks are produced from a fixed 20 ms cadence using a time-based budget
/// (`ticks owed = rate × stocks × elapsed`), so the configured rate holds
/// even if the timer fires late, and high rates cost one timer, not hundreds.
class MarketFeed {
  MarketFeed({
    required Iterable<Stock> stocks,
    int ticksPerSecondPerStock = defaultTickRate,
    Random? random,
  })  : _random = random ?? Random(),
        tickRate = ValueNotifier(ticksPerSecondPerStock) {
    for (final stock in stocks) {
      _quotes[stock.symbol] = ValueNotifier(Quote(
        symbol: stock.symbol,
        price: stock.basePrice,
        previousClose: stock.basePrice,
      ));
    }
    _symbols = List.unmodifiable(_quotes.keys);
    for (final stock in stocks) {
      _history[stock.symbol] = _seedHistory(stock.basePrice);
    }
  }

  static const defaultTickRate = 2;

  /// Rates offered by the debug sheet (ticks / second / stock).
  static const tickRatePresets = [1, 2, 5, 10, 20];

  static const _cadence = Duration(milliseconds: 20);
  static const _maxCatchUp = 0.25; // seconds; avoids bursts after a stall.
  static const _volatility = 0.0004; // ≈ 0.04 % per tick.
  static const _meanReversion = 0.002;
  static const _tickSizePaise = 5; // NSE tick size for equities: ₹0.05.
  static const _circuitLimit = 0.10; // ±10 % band around previous close.
  static const _historyLength = 40;
  static const _sampleEveryMs = 400;

  /// Configurable emission rate, per stock, per second.
  final ValueNotifier<int> tickRate;

  /// Ticks actually emitted during the last full second (all stocks).
  final ValueNotifier<int> measuredTicksPerSecond = ValueNotifier(0);

  final Random _random;
  final Map<String, ValueNotifier<Quote>> _quotes = {};
  late final List<String> _symbols;
  final Map<String, List<int>> _history = {};
  final Map<String, int> _lastSampleMs = {};

  final Stopwatch _clock = Stopwatch();
  Timer? _emitTimer;
  Timer? _statsTimer;
  int _lastMicros = 0;
  double _budget = 0;
  int _tickCount = 0;

  bool get isRunning => _emitTimer != null;

  /// Live, shared quote for [symbol].
  ValueListenable<Quote> quoteOf(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'No quote for symbol');
    }
    return notifier;
  }

  /// Recent prices (paise), oldest first, for sparklines. This is the live
  /// list – read it, don't mutate it. The last element tracks the LTP.
  List<int> historyOf(String symbol) => _history[symbol]!;

  /// Current quote for [symbol] (use for one-off reads, e.g. at order time).
  Quote latest(String symbol) => quoteOf(symbol).value;

  /// Forces a price. Test seam only.
  @visibleForTesting
  void debugSetPrice(String symbol, Money price) {
    final notifier = _quotes[symbol]!;
    notifier.value = notifier.value.ticked(price);
  }

  void start() {
    if (isRunning) return;
    _clock.start();
    _lastMicros = _clock.elapsedMicroseconds;
    _emitTimer = Timer.periodic(_cadence, (_) => _pump());
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      measuredTicksPerSecond.value = _tickCount;
      _tickCount = 0;
    });
  }

  void stop() {
    _emitTimer?.cancel();
    _statsTimer?.cancel();
    _emitTimer = null;
    _statsTimer = null;
    _clock.stop();
    _budget = 0;
  }

  void dispose() {
    stop();
    tickRate.dispose();
    measuredTicksPerSecond.dispose();
    for (final notifier in _quotes.values) {
      notifier.dispose();
    }
  }

  void _pump() {
    final now = _clock.elapsedMicroseconds;
    final elapsed = min((now - _lastMicros) / 1e6, _maxCatchUp);
    _lastMicros = now;

    _budget += tickRate.value * _symbols.length * elapsed;
    while (_budget >= 1) {
      _budget -= 1;
      _emitRandomTick();
    }
  }

  void _emitRandomTick() {
    final notifier = _quotes[_symbols[_random.nextInt(_symbols.length)]]!;
    final quote = notifier.value;
    final next = _nextPrice(quote);
    if (next == quote.price) return;
    _tickCount++;
    _record(quote.symbol, next);
    notifier.value = quote.ticked(next);
  }

  /// Keeps the sparkline window: one sample per [_sampleEveryMs], with the
  /// newest point always following the current price.
  void _record(String symbol, Money price) {
    final history = _history[symbol]!;
    final now = _clock.elapsedMilliseconds;
    if (now - (_lastSampleMs[symbol] ?? 0) >= _sampleEveryMs) {
      _lastSampleMs[symbol] = now;
      history.add(price.paise);
      if (history.length > _historyLength) history.removeAt(0);
    } else {
      history[history.length - 1] = price.paise;
    }
  }

  /// Plausible backfill so charts aren't empty on launch; ends at [base].
  List<int> _seedHistory(Money base) {
    var price = base.paise.toDouble();
    final points = <int>[base.paise];
    for (var i = 1; i < _historyLength; i++) {
      price += base.paise * 0.0012 * (_random.nextDouble() - 0.5) * 2;
      points.add((price / _tickSizePaise).round() * _tickSizePaise);
    }
    return points.reversed.toList();
  }

  /// Mean-reverting random walk on a 5-paise grid, kept inside the circuit
  /// band. Always moves by at least one tick so the UI visibly reacts.
  Money _nextPrice(Quote quote) {
    final current = quote.price.paise;
    final reference = quote.previousClose.paise;

    // Sum of three uniforms ≈ a bell curve with σ ≈ 1 after scaling.
    final noise =
        (_random.nextDouble() + _random.nextDouble() + _random.nextDouble() - 1.5) * 2;
    final drift = (reference - current) * _meanReversion;
    final target = current + current * _volatility * noise + drift;

    var snapped = (target / _tickSizePaise).round() * _tickSizePaise;
    if (snapped == current) {
      snapped += _random.nextBool() ? _tickSizePaise : -_tickSizePaise;
    }

    final floor =
        (reference * (1 - _circuitLimit) / _tickSizePaise).ceil() * _tickSizePaise;
    final ceiling =
        (reference * (1 + _circuitLimit) / _tickSizePaise).floor() * _tickSizePaise;
    return Money.fromPaise(max(floor, min(ceiling, snapped)));
  }
}
