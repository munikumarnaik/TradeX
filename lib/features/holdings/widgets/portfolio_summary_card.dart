import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_money.dart';
import '../../../domain/holding.dart';

/// Totals at the top of Holdings. The numbers come from [PortfolioSummary],
/// built from the same valuations the rows use, so the header always equals
/// the sum of the rows.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({
    super.key,
    required this.valuations,
    required this.balance,
  });

  final List<HoldingValuation> valuations;
  final Money balance;

  static const _palette = [
    AppColors.accent,
    AppColors.accentAlt,
    AppColors.gain,
    Color(0xFFFFB84D),
    Color(0xFFFF7AC6),
    Color(0xFF9AA5C4),
  ];

  static Color colorFor(int index) => _palette[index % _palette.length];

  @override
  Widget build(BuildContext context) {
    final summary = PortfolioSummary.of(valuations);
    final color = AppColors.forSign(summary.pnl.sign);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accent.withValues(alpha: 0.38),
            AppColors.accentAlt.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Current value', style: AppText.caption),
          const SizedBox(height: 6),
          AnimatedMoneyText(
            value: summary.currentValue,
            duration: const Duration(milliseconds: 350),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              fontFeatures: AppText.tabular,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: color.withValues(alpha: 0.16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  summary.pnl.isNegative
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 6),
                AnimatedMoneyText(
                  value: summary.pnl,
                  signed: true,
                  duration: const Duration(milliseconds: 350),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    fontFeatures: AppText.tabular,
                  ),
                ),
                Text(
                  '  ${formatPercent(summary.pnlPercent)}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    fontFeatures: AppText.tabular,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _AllocationBar(valuations: valuations, total: summary.currentValue),
          const SizedBox(height: 18),
          Row(
            children: [
              _Metric(label: 'Invested', value: summary.invested.format()),
              _Metric(
                label: 'Total P&L',
                value: summary.pnl.format(signed: true),
                color: color,
              ),
              _Metric(label: 'Available', value: balance.format(), alignEnd: true),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stacked bar showing each holding's share of the portfolio.
class _AllocationBar extends StatelessWidget {
  const _AllocationBar({required this.valuations, required this.total});

  final List<HoldingValuation> valuations;
  final Money total;

  @override
  Widget build(BuildContext context) {
    if (total.paise <= 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  for (var i = 0; i < valuations.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      width: constraints.maxWidth *
                          valuations[i].currentValue.paise /
                          total.paise,
                      color: PortfolioSummaryCard.colorFor(i),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            for (var i = 0; i < valuations.length && i < 4; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: PortfolioSummaryCard.colorFor(i),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${valuations[i].symbol} '
                    '${(valuations[i].currentValue.paise * 100 / total.paise).toStringAsFixed(0)}%',
                    style: AppText.caption,
                  ),
                ],
              ),
            if (valuations.length > 4)
              Text('+${valuations.length - 4} more', style: AppText.caption),
          ],
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment:
            alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
