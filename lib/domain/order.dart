import 'package:flutter/foundation.dart';

import '../core/money.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? 'Buy' : 'Sell';
}

@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.timestamp,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  final Money price;
  final DateTime timestamp;

  Money get value => price.times(quantity);

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'price': price.paise,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory Order.fromJson(Map<String, Object?> json) => Order(
        id: json['id']! as String,
        symbol: json['symbol']! as String,
        side: OrderSide.values.byName(json['side']! as String),
        quantity: json['quantity']! as int,
        price: Money.fromPaise(json['price']! as int),
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(json['timestamp']! as int),
      );
}

@immutable
class OrderResult {
  const OrderResult.success(Order this.order) : error = null;
  const OrderResult.failure(String this.error) : order = null;

  final Order? order;
  final String? error;

  bool get isSuccess => order != null;
}
