import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/money.dart';
import '../../domain/holding.dart';
import '../../domain/order.dart';
import '../market/stock_catalog.dart';

/// Everything persisted for the trading account.
@immutable
class PortfolioSnapshot {
  const PortfolioSnapshot({
    required this.balance,
    required this.holdings,
    required this.orders,
  });

  final Money balance;
  final List<Holding> holdings;

  /// Newest first.
  final List<Order> orders;
}

class PortfolioRepository {
  PortfolioRepository(this._prefs);

  static const _key = 'portfolio_v1';
  final SharedPreferences _prefs;

  /// Returns `null` when nothing valid is stored (first run or corruption).
  PortfolioSnapshot? load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return PortfolioSnapshot(
        balance: Money.fromPaise(json['balance']! as int),
        holdings: [
          for (final h in json['holdings']! as List)
            Holding.fromJson(Map<String, Object?>.from(h as Map)),
        ].where((h) => StockCatalog.contains(h.symbol)).toList(),
        orders: [
          for (final o in json['orders']! as List)
            Order.fromJson(Map<String, Object?>.from(o as Map)),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(PortfolioSnapshot snapshot) => _prefs.setString(
        _key,
        jsonEncode({
          'balance': snapshot.balance.paise,
          'holdings': [for (final h in snapshot.holdings) h.toJson()],
          'orders': [for (final o in snapshot.orders) o.toJson()],
        }),
      );

  Future<void> clear() => _prefs.remove(_key);
}
