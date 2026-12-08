import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/repositories/watchlist_repository.dart';
import '../domain/watchlist.dart';

class WatchlistController extends ChangeNotifier {
  WatchlistController(this._repository) : _watchlists = _repository.load() {
    _selectedId = _watchlists.isEmpty ? null : _watchlists.first.id;
  }

  static const maxNameLength = 24;

  final WatchlistRepository _repository;
  List<Watchlist> _watchlists;
  String? _selectedId;

  List<Watchlist> get watchlists => UnmodifiableListView(_watchlists);

  Watchlist? get selected {
    for (final w in _watchlists) {
      if (w.id == _selectedId) return w;
    }
    return null;
  }

  void select(String id) {
    if (_selectedId == id) return;
    _selectedId = id;
    notifyListeners();
  }

  // ── Watchlist management ────────────────────────────────────────────────

  /// Returns a user-facing error, or `null` if [raw] is an acceptable name.
  String? validateName(String raw, {String? excludingId}) {
    final name = raw.trim();
    if (name.isEmpty) return 'Enter a name';
    if (name.length > maxNameLength) {
      return 'Keep it under $maxNameLength characters';
    }
    final taken = _watchlists.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == name.toLowerCase(),
    );
    return taken ? 'You already have a watchlist with this name' : null;
  }

  /// Creates and selects a watchlist. Returns an error message on failure.
  String? create(String name) {
    final error = validateName(name);
    if (error != null) return error;
    final watchlist = Watchlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
    );
    _watchlists = [..._watchlists, watchlist];
    _selectedId = watchlist.id;
    _commit();
    return null;
  }

  String? rename(String id, String name) {
    final error = validateName(name, excludingId: id);
    if (error != null) return error;
    _update(id, (w) => w.copyWith(name: name.trim()));
    return null;
  }

  void delete(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return;
    _watchlists = [..._watchlists]..removeAt(index);
    if (_selectedId == id) {
      _selectedId = _watchlists.isEmpty
          ? null
          : _watchlists[index.clamp(0, _watchlists.length - 1)].id;
    }
    _commit();
  }

  // ── Stocks within a watchlist ───────────────────────────────────────────

  bool contains(String id, String symbol) =>
      _watchlists.any((w) => w.id == id && w.symbols.contains(symbol));

  void toggleSymbol(String id, String symbol) =>
      contains(id, symbol) ? removeSymbol(id, symbol) : addSymbol(id, symbol);

  void addSymbol(String id, String symbol) {
    if (contains(id, symbol)) return;
    _update(id, (w) => w.copyWith(symbols: [...w.symbols, symbol]));
  }

  /// Removes [symbol] and returns the index it occupied (for undo), or
  /// `null` if it wasn't there.
  int? removeSymbol(String id, String symbol) {
    int? index;
    _update(id, (w) {
      index = w.symbols.indexOf(symbol);
      if (index! < 0) return w;
      return w.copyWith(symbols: [...w.symbols]..removeAt(index!));
    });
    return index == null || index! < 0 ? null : index;
  }

  void insertSymbol(String id, String symbol, int index) {
    if (contains(id, symbol)) return;
    _update(id, (w) {
      final symbols = [...w.symbols];
      symbols.insert(index.clamp(0, symbols.length), symbol);
      return w.copyWith(symbols: symbols);
    });
  }

  /// [newIndex] follows Flutter's `ReorderableListView.onReorder` contract
  /// (the index *before* the dragged item is removed).
  void reorder(String id, int oldIndex, int newIndex) {
    _update(id, (w) {
      final symbols = [...w.symbols];
      if (oldIndex < 0 || oldIndex >= symbols.length) return w;
      if (newIndex > oldIndex) newIndex -= 1;
      symbols.insert(newIndex.clamp(0, symbols.length - 1), symbols.removeAt(oldIndex));
      return w.copyWith(symbols: symbols);
    });
  }

  // ── Internals ───────────────────────────────────────────────────────────

  void _update(String id, Watchlist Function(Watchlist) change) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return;
    final updated = change(_watchlists[index]);
    if (identical(updated, _watchlists[index])) return;
    _watchlists = [..._watchlists]..[index] = updated;
    _commit();
  }

  void _commit() {
    unawaited(_repository.save(_watchlists));
    notifyListeners();
  }
}
