import 'package:flutter/material.dart';

import '../formatters.dart';
import '../money.dart';
import '../theme/app_theme.dart';

/// `▲ +12.35  +0.42%` coloured by direction.
class ChangeLabel extends StatelessWidget {
  const ChangeLabel({
    super.key,
    required this.change,
    required this.percent,
    this.fontSize = 12,
  });

  final Money change;
  final double percent;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forSign(change.sign);
    final icon = change.isPositive
        ? Icons.arrow_drop_up_rounded
        : change.isNegative
            ? Icons.arrow_drop_down_rounded
            : Icons.remove_rounded;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: fontSize + 8, color: color),
        Text(
          '${change.format(signed: true, symbol: false)}  ${formatPercent(percent)}',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: color,
            fontFeatures: AppText.tabular,
          ),
        ),
      ],
    );
  }
}
