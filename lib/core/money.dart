import 'package:flutter/foundation.dart';

/// An exact amount of Indian rupees, stored as an integer number of paise.
///
/// All money arithmetic in the app goes through this type so that no
/// floating-point drift can ever reach the user (`0.1 + 0.2 != 0.3` in
/// `double`, but `10 paise + 20 paise == 30 paise` here).
@immutable
class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  /// Convenience for non-negative literals, e.g. `Money.rupees(2950, 55)`.
  const Money.rupees(int rupees, [int paise = 0]) : paise = rupees * 100 + paise;

  static const zero = Money.fromPaise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  /// -1, 0 or 1 – handy for picking gain / loss colours.
  int get sign => paise.sign;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);
  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Price × quantity. Exact.
  Money times(int quantity) => Money.fromPaise(paise * quantity);

  /// `this × numerator / denominator`, rounded half away from zero.
  Money scaled(int numerator, int denominator) =>
      Money.fromPaise(_divideRounded(paise * numerator, denominator));

  /// `this / divisor`, rounded half away from zero (e.g. average cost).
  Money dividedBy(int divisor) => Money.fromPaise(_divideRounded(paise, divisor));

  /// How many whole units priced at [unitPrice] fit into this amount.
  int unitsAffordableAt(Money unitPrice) =>
      unitPrice.paise <= 0 || paise <= 0 ? 0 : paise ~/ unitPrice.paise;

  /// `this` as a percentage of [base]. For display only.
  double percentOf(Money base) =>
      base.paise == 0 ? 0 : paise * 100 / base.paise;

  static int _divideRounded(int numerator, int denominator) {
    assert(denominator > 0, 'denominator must be positive');
    final magnitude = (numerator.abs() * 2 + denominator) ~/ (2 * denominator);
    return numerator < 0 ? -magnitude : magnitude;
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money($paise paise)';
}
