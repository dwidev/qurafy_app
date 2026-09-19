import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/khatam_schedule.dart';

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

class PlanTimelineList extends StatelessWidget {
  final List<KhatamSchedule> schedules;
  final String? currentScheduleId;
  final String? emptyMessage;

  const PlanTimelineList({
    super.key,
    required this.schedules,
    this.currentScheduleId,
    this.emptyMessage,
  });

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthNames[date.month - 1]}';
  }

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    if (schedules.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 16.0),
        child: Center(
          child: Text(
            emptyMessage ?? 'Belum ada jadwal perjalanan.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: schedules.length,
      separatorBuilder: (context, index) {
        final current = schedules[index];
        final next = schedules[index + 1];

        // Milestone separator saat berganti Juz
        final currentJuz = current.endPosition.juz ?? current.startPosition.juz;
        final nextJuz = next.startPosition.juz;
        final isJuzTransition =
            currentJuz != null && nextJuz != null && currentJuz != nextJuz;

        if (isJuzTransition) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 2.0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 1.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.edgeSoft.withValues(alpha: 0.1),
                          colors.edge,
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.bookmark,
                        size: 10.0,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        'MASUK JUZ $nextJuz',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 1.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.edge,
                          colors.edgeSoft.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return const SizedBox(height: 6.0);
      },
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        final isCompleted = schedule.isCompleted;
        final isMissed = schedule.isMissed;
        final isToday =
            schedule.id == currentScheduleId ||
            schedule.status == 'today' ||
            (schedule.status == null && _isDateToday(schedule.scheduledDate));

        return _buildCompactCard(
          context: context,
          schedule: schedule,
          isToday: isToday,
          isCompleted: isCompleted,
          isMissed: isMissed,
          colors: colors,
          typography: typography,
          isDark: isDark,
        );
      },
    );
  }

  Widget _buildCompactCard({
    required BuildContext context,
    required KhatamSchedule schedule,
    required bool isToday,
    required bool isCompleted,
    required bool isMissed,
    required dynamic colors,
    required dynamic typography,
    required bool isDark,
  }) {
    final startPage = schedule.startPosition.page ?? 1;
    final endPage = schedule.endPosition.page ?? 1;
    final pageCount = (endPage - startPage + 1).clamp(1, 604);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: isToday
            ? (isDark ? const Color(0xFF161E18) : const Color(0xFFF7FCF9))
            : colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: isToday
              ? colors.accent.withValues(alpha: isDark ? 0.6 : 0.45)
              : (isCompleted
                    ? colors.edgeSoft
                    : colors.edge.withValues(alpha: isDark ? 0.7 : 0.5)),
          width: isToday ? 1.3 : 1.0,
        ),
        boxShadow: isToday
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: isDark ? 0.12 : 0.06),
                  blurRadius: 8.0,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.02),
                  blurRadius: 4.0,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Compact Day Emblem
            Container(
              width: 38.0,
              height: 40.0,
              decoration: BoxDecoration(
                color: isToday
                    ? colors.accent.withValues(alpha: isDark ? 0.2 : 0.12)
                    : (isCompleted ? colors.edgeSoft : colors.surface),
                borderRadius: BorderRadius.circular(9.0),
                border: Border.all(
                  color: isToday
                      ? colors.accent.withValues(alpha: 0.3)
                      : colors.edgeSoft,
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'HARI',
                    style: typography.caption.copyWith(
                      color: isToday ? colors.accent : colors.muted,
                      fontSize: 8.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    '${schedule.dayNumber}',
                    style: typography.heading.copyWith(
                      color: isToday ? colors.accent : colors.ink,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 11.0),

            // Content: Verse range & meta
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    schedule.formattedVerseRange,
                    style: typography.body.copyWith(
                      color: isMissed ? colors.muted : colors.ink,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 13.0,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2.5),
                  Row(
                    children: [
                      Text(
                        'Hal. $startPage–$endPage ($pageCount hal)',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        ' • ',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 11.0,
                        ),
                      ),
                      Text(
                        _formatDate(schedule.scheduledDate),
                        style: typography.caption.copyWith(
                          color: isToday ? colors.accent : colors.faint,
                          fontSize: 11.0,
                          fontWeight: isToday
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      if (schedule.estimatedReading != null) ...[
                        Text(
                          ' • ',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 11.0,
                          ),
                        ),
                        Text(
                          '~${schedule.estimatedReading}',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 6.0),

            // Trailing Status Emblem
            _buildTrailingEmblem(
              isToday: isToday,
              isCompleted: isCompleted,
              isMissed: isMissed,
              colors: colors,
              typography: typography,
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrailingEmblem({
    required bool isToday,
    required bool isCompleted,
    required bool isMissed,
    required dynamic colors,
    required dynamic typography,
    required bool isDark,
  }) {
    if (isCompleted) {
      return Container(
        width: 24.0,
        height: 24.0,
        decoration: BoxDecoration(
          color: colors.accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: isDark ? 0.3 : 0.18),
              blurRadius: 4.0,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(LucideIcons.check, size: 13.0, color: colors.onAccent),
      );
    }

    if (isToday) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 3.5),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: isDark ? 0.25 : 0.14),
          borderRadius: BorderRadius.circular(6.0),
          border: Border.all(
            color: colors.accent.withValues(alpha: 0.35),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4.0),
            Text(
              'Hari Ini',
              style: typography.caption.copyWith(
                color: colors.accent,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (isMissed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(5.0),
        ),
        child: Text(
          'Terlewat',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
