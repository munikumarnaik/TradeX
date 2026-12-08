import 'package:intl/intl.dart';

import 'money.dart';

String formatIndianInt(int value) {
  final digits = value.abs().toString();
  final sign = value < 0 ? '-' : '';
  if (digits.length <= 3) return '$sign$digits';
  final head = digits.substring(0, digits.length - 3);
  final tail = digits.substring(digits.length - 3);
  final groupedHead = head.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{2})+$)'),
    (m) => '${m[1]},',
  );
  return '$sign$groupedHead,$tail';
}

extension MoneyFormatting on Money {
  String format({bool signed = false, bool symbol = true}) {
    final abs = paise.abs();
    final sign = paise < 0 ? '-' : (signed && paise > 0 ? '+' : '');
    final rupees = formatIndianInt(abs ~/ 100);
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return '$sign${symbol ? '₹' : ''}$rupees.$fraction';
  }
}

String formatPercent(double value, {bool signed = true}) {
  final hundredths = (value * 100).round();
  final abs = hundredths.abs();
  final sign = hundredths < 0 ? '-' : (signed && hundredths > 0 ? '+' : '');
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
}

String formatQuantity(int quantity) => formatIndianInt(quantity);

final DateFormat _orderTimeFormat = DateFormat('d MMM yyyy, h:mm a');
String formatOrderTime(DateTime time) => _orderTimeFormat.format(time);
