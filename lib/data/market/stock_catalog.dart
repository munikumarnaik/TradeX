import '../../core/money.dart';
import '../../domain/stock.dart';

/// The ten tradable stocks used throughout the app.
abstract final class StockCatalog {
  static const all = <Stock>[
    Stock(symbol: 'RELIANCE', name: 'Reliance Industries', basePrice: Money.rupees(2950)),
    Stock(symbol: 'TCS', name: 'Tata Consultancy Services', basePrice: Money.rupees(4100)),
    Stock(symbol: 'INFY', name: 'Infosys', basePrice: Money.rupees(1780)),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', basePrice: Money.rupees(1680)),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank', basePrice: Money.rupees(1230)),
    Stock(symbol: 'SBIN', name: 'State Bank of India', basePrice: Money.rupees(820)),
    Stock(symbol: 'ITC', name: 'ITC Limited', basePrice: Money.rupees(465)),
    Stock(symbol: 'LT', name: 'Larsen & Toubro', basePrice: Money.rupees(3650)),
    Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel', basePrice: Money.rupees(1540)),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank', basePrice: Money.rupees(1180)),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);

  static Stock bySymbol(String symbol) {
    final stock = _bySymbol[symbol];
    if (stock == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown stock');
    return stock;
  }
}
