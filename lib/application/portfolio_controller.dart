import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../core/money.dart';
import '../data/market/market_feed.dart';
import '../data/repositories/portfolio_repository.dart';
import '../domain/holding.dart';
import '../domain/order.dart';
import '../domain/order_validator.dart';

/// Owns the wallet, holdings and order history, and is the only place that
/// executes orders.
class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required PortfolioRepository repository,
    required MarketFeed feed,
  })  : _repository = repository,
        _feed = feed {
    final snapshot = repository.load();
    _balance = snapshot?.balance ?? initialBalance;
    for (final holding in snapshot?.holdings ?? const <Holding>[]) {
      _holdings[holding.symbol] = holding;
    }
    _orders.addAll(snapshot?.orders ?? const <Order>[]);
  }

  static const initialBalance = Money.rupees(1000000);

  final PortfolioRepository _repository;
  final MarketFeed _feed;

  late Money _balance;
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = [];

  Money get balance => _balance;

  /// Holdings in the order they were first acquired.
  List<Holding> get holdings => UnmodifiableListView(_holdings.values);

  /// Newest first.
  List<Order> get orders => UnmodifiableListView(_orders);

  Holding? holdingOf(String symbol) => _holdings[symbol];
  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;

  /// Executes a market order at the LTP *at this instant*.
  ///
  /// The checks are repeated here – even though the ticket validates live –
  /// because the price may have moved between the last frame and the tap.
  OrderResult placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) {
    final price = _feed.latest(symbol).price;
    final error = OrderValidator.checkCapacity(
      side: side,
      symbol: symbol,
      quantity: quantity,
      price: price,
      balance: _balance,
      heldQuantity: heldQuantity(symbol),
    );
    if (error != null) return OrderResult.failure(error);

    final order = Order(
      id: 'ORD-${(_orders.length + 1).toString().padLeft(5, '0')}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      timestamp: DateTime.now(),
    );

    final existing = _holdings[symbol];
    switch (side) {
      case OrderSide.buy:
        _balance -= order.value;
        _holdings[symbol] = existing == null
            ? Holding(symbol: symbol, quantity: quantity, invested: order.value)
            : existing.bought(quantity, order.value);
      case OrderSide.sell:
        _balance += order.value;
        final remaining = existing!.sold(quantity);
        if (remaining == null) {
          _holdings.remove(symbol);
        } else {
          _holdings[symbol] = remaining;
        }
    }
    _orders.insert(0, order);

    _persist();
    notifyListeners();
    return OrderResult.success(order);
  }

  /// Restores the starting balance and clears holdings and order history.
  Future<void> reset() async {
    _balance = initialBalance;
    _holdings.clear();
    _orders.clear();
    notifyListeners();
    await _repository.clear();
  }

  void _persist() {
    unawaited(_repository.save(PortfolioSnapshot(
      balance: _balance,
      holdings: _holdings.values.toList(),
      orders: List.of(_orders),
    )));
  }
}
