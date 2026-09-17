import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class DailyReadingPoint {
  final String dayLabel; // 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'
  final int minutesRead;
  final int versesRead;
  final bool isToday;

  const DailyReadingPoint({
    required this.dayLabel,
    required this.minutesRead,
    required this.versesRead,
    this.isToday = false,
  });
}

class ReadingBarChart extends StatelessWidget {
  final List<DailyReadingPoint> points;
  final int maxMinutes;

  const ReadingBarChart({
    super.key,
    required this.points,
    this.maxMinutes = 60,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AKTIVITAS MEMBACA MINGGU INI',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Menit / Hari',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Bar chart representation
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: points.map((point) {
                final heightFactor = (point.minutesRead / maxMinutes).clamp(
                  0.05,
                  1.0,
                );
                final isCompleted = point.minutesRead > 0;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (point.minutesRead > 0)
                          Text(
                            '${point.minutesRead}m',
                            style: typography.caption.copyWith(
                              color: point.isToday
                                  ? colors.accent
                                  : colors.muted,
                              fontSize: 10.0,
                              fontWeight: point.isToday
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                          )
                        else
                          Text(
                            '-',
                            style: typography.caption.copyWith(
                              color: colors.faint,
                              fontSize: 10.0,
                            ),
                          ),
                        const SizedBox(height: 4),

                        // Bar
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: isCompleted ? heightFactor : 0.04,
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: point.isToday
                                      ? colors.accent
                                      : isCompleted
                                      ? colors.ink
                                      : colors.edgeSoft,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Day label
                        Text(
                          point.dayLabel,
                          style: typography.caption.copyWith(
                            color: point.isToday ? colors.ink : colors.muted,
                            fontWeight: point.isToday
                                ? FontWeight.bold
                                : FontWeight.w500,
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                    ),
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
