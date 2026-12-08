import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/watchlist.dart';
import '../market/stock_catalog.dart';

/// Persists watchlists as JSON. Reads are synchronous (the preferences
/// instance is loaded once at start-up); writes are asynchronous.
class WatchlistRepository {
  WatchlistRepository(this._prefs);

  static const _key = 'watchlists_v1';
  final SharedPreferences _prefs;

  List<Watchlist> load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return _defaults();
    try {
      final decoded = jsonDecode(raw) as List;
      return [
        for (final item in decoded)
          _sanitised(Watchlist.fromJson(Map<String, Object?>.from(item as Map))),
      ];
    } catch (_) {
      // Corrupt or incompatible data must never brick the app.
      return _defaults();
    }
  }

  Future<void> save(List<Watchlist> watchlists) => _prefs.setString(
        _key,
        jsonEncode([for (final w in watchlists) w.toJson()]),
      );

  /// Drops unknown symbols and duplicates.
  Watchlist _sanitised(Watchlist w) => w.copyWith(
        symbols: w.symbols.where(StockCatalog.contains).toSet().toList(),
      );

  /// First-run content. Two lists share HDFCBANK on purpose.
  List<Watchlist> _defaults() => const [
        Watchlist(
          id: 'default-favourites',
          name: 'Favourites',
          symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
        ),
        Watchlist(
          id: 'default-banking',
          name: 'Banking',
          symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ];
}
