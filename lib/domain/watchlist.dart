import 'package:flutter/foundation.dart';

@immutable
class Watchlist {
  const Watchlist({
    required this.id,
    required this.name,
    this.symbols = const [],
  });

  final String id;
  final String name;

  /// Ordered; the order is the user's drag-and-drop order.
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: symbols ?? this.symbols,
      );

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<String, Object?> json) => Watchlist(
        id: json['id']! as String,
        name: json['name']! as String,
        symbols: List<String>.from(json['symbols']! as List),
      );
}
