import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';

import '../../domain/entities/khatam_schedule.dart';

enum TimelineItemStatus { completed, missed, inProgress, pending }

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (schedules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 16.0),
          child: Text(
            emptyMessage ?? 'Belum ada jadwal perjalanan.',
            style: typography.body.copyWith(color: colors.muted, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: schedules.length,
      itemBuilder: (context, index) {
        final schedule = schedules[index];
        final isFirst = index == 0;
        final isLast = index == schedules.length - 1;

        final isCompleted = schedule.isCompleted;
        final isMissed = schedule.isMissed;
        final isToday =
            schedule.id == currentScheduleId ||
            schedule.status == 'today' ||
            (schedule.status == null && _isDateToday(schedule.scheduledDate));

        final isUpcoming = !isCompleted && !isMissed && !isToday;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Minimalist Vertical Rail
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: 1.5,
                        color: isFirst
                            ? Colors.transparent
                            : (isCompleted || isToday
                                  ? colors.accent.withValues(alpha: 0.5)
                                  : colors.edge),
                      ),
                    ),
                    _buildTimelineNode(
                      isCompleted: isCompleted,
                      isToday: isToday,
                      isMissed: isMissed,
                      isUpcoming: isUpcoming,
                      dayNumber: schedule.dayNumber,
                      colors: colors,
                      typography: typography,
                    ),
                    Expanded(
                      child: Container(
                        width: 1.5,
                        color: isLast
                            ? Colors.transparent
                            : (isCompleted
                                  ? colors.accent.withValues(alpha: 0.5)
                                  : colors.edge),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Compact & Informative Content Tile (Static, clean display)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusMd,
                      ),
                      border: Border.all(
                        color: isToday ? colors.accent : colors.edge,
                        width: isToday ? 1.5 : 1,
                      ),
                      boxShadow: isToday
                          ? [
                              BoxShadow(
                                color: colors.accent.withValues(alpha: 0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Top Row: Day Pill + Surah Range + Status Chip
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isToday
                                    ? colors.accentSoft
                                    : colors.edgeSoft,
                                borderRadius: BorderRadius.circular(
                                  QurafySpacing.radiusSm,
                                ),
                              ),
                              child: Text(
                                'D${schedule.dayNumber}',
                                style: typography.caption.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isToday ? colors.accent : colors.ink,
                                  fontSize: 10.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                schedule.formattedVerseRange,
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                  fontSize: 13.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildStatusChip(
                              isCompleted: isCompleted,
                              isToday: isToday,
                              isMissed: isMissed,
                              isUpcoming: isUpcoming,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Bottom Row: Page/Juz Info + Date & Duration
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hal. ${schedule.startPosition.page ?? 1}–${schedule.endPosition.page ?? 1} (Juz ${schedule.startPosition.juz ?? 1})',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 11.0,
                              ),
                            ),
                            Text(
                              '${_formatDate(schedule.scheduledDate)}${schedule.estimatedReading != null ? ' • ~${schedule.estimatedReading}' : ''}',
                              style: typography.caption.copyWith(
                                color: colors.faint,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimelineNode({
    required bool isCompleted,
    required bool isToday,
    required bool isMissed,
    required bool isUpcoming,
    required int dayNumber,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    if (isCompleted) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
        child: Icon(LucideIcons.check, size: 10, color: colors.onAccent),
      );
    } else if (isToday) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.accent, width: 2),
        ),
        child: Center(
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    } else if (isMissed) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          shape: BoxShape.circle,
          border: Border.all(color: colors.edge, width: 1),
        ),
        child: Icon(LucideIcons.minus, size: 9, color: colors.muted),
      );
    } else {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          shape: BoxShape.circle,
          border: Border.all(color: colors.edge, width: 1),
        ),
      );
    }
  }

  Widget _buildStatusChip({
    required bool isCompleted,
    required bool isToday,
    required bool isMissed,
    required bool isUpcoming,
  }) {
    if (isCompleted) {
      return const QfChip(
        label: 'SELESAI',
        variant: QfChipVariant.completed,
        shape: QfChipShape.square,
      );
    } else if (isToday) {
      return const QfChip(
        label: 'HARI INI',
        variant: QfChipVariant.activeToday,
        shape: QfChipShape.square,
      );
    } else if (isMissed) {
      return const QfChip(
        label: 'TERLEWAT',
        variant: QfChipVariant.missed,
        shape: QfChipShape.square,
      );
    } else {
      return const QfChip(
        label: 'MENDATANG',
        variant: QfChipVariant.neutral,
        shape: QfChipShape.square,
      );
    }
  }

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }
}
