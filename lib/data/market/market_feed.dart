import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../domain/quote.dart';
import '../../domain/stock.dart';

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

  static const tickRatePresets = [1, 2, 5, 10, 20];

  static const _cadence = Duration(milliseconds: 20);
  static const _maxCatchUp = 0.25;
  static const _volatility = 0.0004;
  static const _meanReversion = 0.002;
  static const _tickSizePaise = 5;
  static const _circuitLimit = 0.10;
  static const _historyLength = 40;
  static const _sampleEveryMs = 400;

  final ValueNotifier<int> tickRate;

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

  ValueListenable<Quote> quoteOf(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'No quote for symbol');
    }
    return notifier;
  }

  List<int> historyOf(String symbol) => _history[symbol]!;

  Quote latest(String symbol) => quoteOf(symbol).value;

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

  List<int> _seedHistory(Money base) {
    var price = base.paise.toDouble();
    final points = <int>[base.paise];
    for (var i = 1; i < _historyLength; i++) {
      price += base.paise * 0.0012 * (_random.nextDouble() - 0.5) * 2;
      points.add((price / _tickSizePaise).round() * _tickSizePaise);
    }
    return points.reversed.toList();
  }

  Money _nextPrice(Quote quote) {
    final current = quote.price.paise;
    final reference = quote.previousClose.paise;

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
