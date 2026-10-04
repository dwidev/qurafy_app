import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class MonthlyMetricComparison {
  final String label;
  final String thisMonthValue;
  final String lastMonthValue;
  final String deltaText;
  final bool isPositive;

  const MonthlyMetricComparison({
    required this.label,
    required this.thisMonthValue,
    required this.lastMonthValue,
    required this.deltaText,
    required this.isPositive,
  });
}

class MonthlyComparisonCard extends StatelessWidget {
  final List<MonthlyMetricComparison> comparisons;
  final String title;

  const MonthlyComparisonCard({
    super.key,
    required this.comparisons,
    this.title = 'PERBANDINGAN BULANAN',
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          ...comparisons.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == comparisons.length - 1;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: typography.body.copyWith(
                            color: colors.body,
                            fontSize: 13.0,
                          ),
                        ),
                      ),
                      Text(
                        item.lastMonthValue,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        LucideIcons.arrowRight,
                        size: 12,
                        color: colors.faint,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.thisMonthValue,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 13.0,
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (item.lastMonthValue != item.thisMonthValue)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: item.isPositive
                                ? colors.accentSoft
                                : colors.edgeSoft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.deltaText,
                            style: typography.caption.copyWith(
                              color: item.isPositive
                                  ? colors.accent
                                  : colors.muted,
                              fontWeight: FontWeight.bold,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!isLast) Divider(color: colors.edgeSoft, height: 8),
              ],
            );
          }),
        ],
      ),
    );
  }
}
