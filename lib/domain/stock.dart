import 'package:flutter/foundation.dart';

import '../core/money.dart';

@immutable
class Stock {
  const Stock({required this.symbol, required this.name, required this.basePrice});

  final String symbol;
  final String name;

  /// Previous close / starting price used by the mock feed.
  final Money basePrice;
}
