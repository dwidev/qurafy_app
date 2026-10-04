import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

enum CalendarDayState { completed, missed, upcoming, today, paused }

class CalendarDayData {
  final int dayNumber;
  final DateTime date;
  final CalendarDayState state;
  final bool isCurrentMonth;
  final bool hasActivity;

  const CalendarDayData({
    required this.dayNumber,
    required this.date,
    required this.state,
    this.isCurrentMonth = true,
    this.hasActivity = false,
  });
}

class QurafyConsistencyCalendar extends StatelessWidget {
  final String monthTitle;
  final int streakDays;
  final int targetDays;
  final List<List<CalendarDayData>> weeks;
  final ValueChanged<DateTime>? onDayTapped;

  const QurafyConsistencyCalendar({
    super.key,
    required this.monthTitle,
    required this.streakDays,
    required this.targetDays,
    required this.weeks,
    this.onDayTapped,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final daysOfWeek = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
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
          // Header: Judul Kalender & Badge Hari Tilawah
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                monthTitle.toUpperCase(),
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$streakDays / $targetDays Hari Tilawah',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Day of Week Header Row (S, S, R, K, J, S, M)
          Row(
            children: daysOfWeek.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Divider(color: colors.edgeSoft, height: 1),
          const SizedBox(height: 8),

          // 7-Column Calendar Grid
          Column(
            children: weeks.map((week) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.0),
                child: Row(
                  children: week.map((day) {
                    return Expanded(
                      child: Center(
                        child: _buildInteractiveDayCell(
                          day,
                          colors,
                          typography,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Divider(color: colors.edgeSoft, height: 1),
          const SizedBox(height: 10),

          // Legend: Selesai, Hari Ini, Mendatang, Jeda
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 6,
            children: [
              _buildLegendItem(
                color: colors.accent,
                label: 'Selesai',
                isFilled: true,
                colors: colors,
                typography: typography,
              ),
              _buildLegendItem(
                color: colors.ink,
                isOutline: true,
                label: 'Hari Ini',
                colors: colors,
                typography: typography,
              ),
              _buildLegendItem(
                color: colors.edge,
                label: 'Mendatang',
                colors: colors,
                typography: typography,
              ),
              _buildLegendDot(
                color: colors.edge,
                label: 'Jeda',
                colors: colors,
                typography: typography,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    final isClickable = day.hasActivity;

    final cell = _buildDayCell(day, colors, typography);
    if (!isClickable) return cell;

    return InkWell(
      onTap: () => onDayTapped?.call(day.date),
      borderRadius: BorderRadius.circular(17),
      child: cell,
    );
  }

  Widget _buildDayCell(
    CalendarDayData day,
    dynamic colors,
    dynamic typography,
  ) {
    const size = 34.0;

    switch (day.state) {
      case CalendarDayState.completed:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.today:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: day.hasActivity ? colors.accentSoft : colors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: colors.ink, width: 1.5),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.missed:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.upcoming:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: typography.caption.copyWith(
                color: day.isCurrentMonth
                    ? colors.muted
                    : colors.faint.withValues(alpha: 0.35),
                fontSize: 12.0,
              ),
            ),
          ),
        );

      case CalendarDayState.paused:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.edge,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
    }
  }

  Widget _buildLegendDot({
    required Color color,
    required String label,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    bool isOutline = false,
    bool isFilled = false,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isOutline
                ? Colors.transparent
                : isFilled
                ? colors.accentSoft
                : color,
            borderRadius: BorderRadius.circular(2),
            border: isOutline ? Border.all(color: color, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}
