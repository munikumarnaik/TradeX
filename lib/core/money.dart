import 'package:flutter/foundation.dart';

@immutable
class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  const Money.rupees(int rupees, [int paise = 0]) : paise = rupees * 100 + paise;

  static const zero = Money.fromPaise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  int get sign => paise.sign;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);
  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  Money times(int quantity) => Money.fromPaise(paise * quantity);

  Money scaled(int numerator, int denominator) =>
      Money.fromPaise(_divideRounded(paise * numerator, denominator));

  Money dividedBy(int divisor) => Money.fromPaise(_divideRounded(paise, divisor));

  int unitsAffordableAt(Money unitPrice) =>
      unitPrice.paise <= 0 || paise <= 0 ? 0 : paise ~/ unitPrice.paise;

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
