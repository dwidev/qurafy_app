import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class MonthWeekStat {
  final String weekLabel;
  final String dateRange;
  final int minutesRead;
  final int pagesRead;
  final double targetCompletionRate; // 0.0 - 1.0

  const MonthWeekStat({
    required this.weekLabel,
    required this.dateRange,
    required this.minutesRead,
    required this.pagesRead,
    required this.targetCompletionRate,
  });
}

class MonthlyBreakdownCard extends StatelessWidget {
  final String monthTitle;
  final String fullPeriodRange;
  final List<MonthWeekStat> weeks;

  const MonthlyBreakdownCard({
    super.key,
    required this.monthTitle,
    required this.fullPeriodRange,
    required this.weeks,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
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
          // Header with Month Title & Full Period Range
          Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      monthTitle.toUpperCase(),
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fullPeriodRange,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 14.0,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Text(
                    '4 Minggu',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Divider(color: colors.edgeSoft, height: 1),

          // Weekly Breakdown Items
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: 8,
            ),
            child: Column(
              children: weeks.map((week) {
                final percent = (week.targetCompletionRate * 100).round();
                final isCompleted = percent >= 80;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      // Status Dot
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isCompleted ? colors.accent : colors.edge,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Week name
                      Text(
                        week.weekLabel,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          fontSize: 13.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Specific Date Range
                      Text(
                        week.dateRange,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                      const Spacer(),
                      // Stats: Pages
                      Text(
                        '${week.pagesRead} hal',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 13.0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Percentage
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$percent%',
                          textAlign: TextAlign.right,
                          style: typography.caption.copyWith(
                            color: isCompleted ? colors.accent : colors.muted,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
