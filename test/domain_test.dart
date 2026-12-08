import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/formatters.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/domain/holding.dart';
import 'package:trading_app/domain/order.dart';
import 'package:trading_app/domain/order_validator.dart';

void main() {
  group('Money', () {
    test('is exact where doubles drift', () {
      // 0.1 + 0.2 != 0.3 in double arithmetic.
      const a = Money.fromPaise(10);
      const b = Money.fromPaise(20);
      expect(a + b, const Money.fromPaise(30));
    });

    test('order value is exact', () {
      expect(const Money.rupees(1234, 55).times(37), const Money.fromPaise(4567835));
    });

    test('formats with Indian grouping and signs', () {
      expect(const Money.rupees(1234567, 5).format(), '₹12,34,567.05');
      expect(const Money.fromPaise(-1050).format(signed: true), '-₹10.50');
      expect(const Money.fromPaise(5).format(signed: true), '+₹0.05');
      expect(Money.zero.format(signed: true), '₹0.00');
    });

    test('rounds half away from zero when dividing', () {
      expect(const Money.fromPaise(100).dividedBy(3), const Money.fromPaise(33));
      expect(const Money.fromPaise(200).dividedBy(3), const Money.fromPaise(67));
      expect(const Money.fromPaise(-200).dividedBy(3), const Money.fromPaise(-67));
    });

    test('percent formatting never shows negative zero', () {
      expect(formatPercent(-0.001), '0.00%');
      expect(formatPercent(1.5), '+1.50%');
      expect(formatPercent(-12.345), '-12.35%');
    });
  });

  group('Holding', () {
    test('buy accumulates cost exactly; sell keeps average cost', () {
      var h = const Holding(
        symbol: 'TCS',
        quantity: 10,
        invested: Money.rupees(41000),
      );
      h = h.bought(5, const Money.rupees(20750)); // 5 @ 4150
      expect(h.quantity, 15);
      expect(h.invested, const Money.rupees(61750));
      expect(h.averageCost, const Money.fromPaise(411667)); // 4116.666…

      final sold = h.sold(5)!;
      expect(sold.quantity, 10);
      expect(sold.invested, const Money.fromPaise(4116667)); // 61,750.00 - 20,583.33
      expect(h.sold(15), isNull);
    });

    test('valuation and summary add up', () {
      const a = Holding(symbol: 'A', quantity: 10, invested: Money.rupees(1000));
      const b = Holding(symbol: 'B', quantity: 4, invested: Money.rupees(800));
      final va = a.valueAt(const Money.rupees(110)); // +100
      final vb = b.valueAt(const Money.rupees(190)); // -40
      final summary = PortfolioSummary.of([va, vb]);
      expect(summary.pnl, va.pnl + vb.pnl);
      expect(summary.pnl, const Money.rupees(60));
      expect(summary.invested, const Money.rupees(1800));
      expect(va.pnlPercent, closeTo(10, 1e-9));
    });
  });

  group('OrderValidator', () {
    QuantityInput parse(String s) => OrderValidator.parseQuantity(s);

    test('rejects fractional, negative, zero and garbage', () {
      expect(parse('1.5').error, 'Quantity must be a whole number');
      expect(parse('2.').error, 'Quantity must be a whole number');
      expect(parse('-3').error, 'Quantity must be at least 1');
      expect(parse('0').error, 'Quantity must be at least 1');
      expect(parse('-').error, 'Enter a valid quantity');
      expect(parse('1.2.3').error, 'Enter a valid quantity');
      expect(parse('999999').error, contains('Maximum'));
    });

    test('accepts whole positive numbers; empty is neutral', () {
      expect(parse(' 25 ').quantity, 25);
      expect(parse('').isEmpty, isTrue);
    });

    test('buy is blocked above balance, allowed at exactly balance', () {
      String? check(int qty) => OrderValidator.checkCapacity(
            side: OrderSide.buy,
            symbol: 'TCS',
            quantity: qty,
            price: const Money.rupees(100),
            balance: const Money.rupees(1000),
            heldQuantity: 0,
          );
      expect(check(10), isNull);
      expect(check(11), contains('Insufficient balance'));
    });

    test('sell is blocked above holding', () {
      String? check(int qty, int held) => OrderValidator.checkCapacity(
            side: OrderSide.sell,
            symbol: 'TCS',
            quantity: qty,
            price: const Money.rupees(100),
            balance: Money.zero,
            heldQuantity: held,
          );
      expect(check(5, 5), isNull);
      expect(check(6, 5), 'You hold only 5 TCS shares');
      expect(check(1, 0), "You don't hold any TCS shares");
    });
  });
}
