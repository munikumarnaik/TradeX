import 'package:flutter/foundation.dart';

import '../core/formatters.dart';
import '../core/money.dart';
import 'order.dart';

@immutable
class QuantityInput {
  const QuantityInput.valid(int this.quantity) : error = null;
  const QuantityInput.invalid(String this.error) : quantity = null;
  const QuantityInput.empty()
      : quantity = null,
        error = null;

  final int? quantity;
  final String? error;

  bool get isEmpty => quantity == null && error == null;
}

abstract final class OrderValidator {
  static const maxQuantity = 100000;

  static QuantityInput parseQuantity(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const QuantityInput.empty();

    final whole = int.tryParse(text);
    if (whole == null) {
      return double.tryParse(text) != null
          ? const QuantityInput.invalid('Quantity must be a whole number')
          : const QuantityInput.invalid('Enter a valid quantity');
    }
    final error = checkQuantity(whole);
    return error == null
        ? QuantityInput.valid(whole)
        : QuantityInput.invalid(error);
  }

  static String? checkQuantity(int quantity) {
    if (quantity <= 0) return 'Quantity must be at least 1';
    if (quantity > maxQuantity) {
      return 'Maximum ${formatQuantity(maxQuantity)} shares per order';
    }
    return null;
  }

  static String? checkCapacity({
    required OrderSide side,
    required String symbol,
    required int quantity,
    required Money price,
    required Money balance,
    required int heldQuantity,
  }) {
    final quantityError = checkQuantity(quantity);
    if (quantityError != null) return quantityError;

    switch (side) {
      case OrderSide.buy:
        final value = price.times(quantity);
        if (value > balance) {
          return 'Insufficient balance: order needs ${value.format()}, '
              'you have ${balance.format()}';
        }
      case OrderSide.sell:
        if (heldQuantity == 0) return "You don't hold any $symbol shares";
        if (quantity > heldQuantity) {
          return 'You hold only ${formatQuantity(heldQuantity)} '
              '$symbol ${heldQuantity == 1 ? 'share' : 'shares'}';
        }
    }
    return null;
  }
}
