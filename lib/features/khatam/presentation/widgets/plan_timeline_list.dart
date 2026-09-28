import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/khatam_schedule.dart';
import 'reflection_badge.dart';
import 'reflection_history_dialog.dart';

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

  /// Rentang jeda rencana (Mode Jeda). Hari di dalamnya ditandai netral
  /// "Dijeda" — bukan "Terlewat", karena jeda bukan kegagalan.
  final DateTime? pausedFrom;
  final DateTime? pausedUntil;

  const PlanTimelineList({
    super.key,
    required this.schedules,
    this.currentScheduleId,
    this.emptyMessage,
    this.pausedFrom,
    this.pausedUntil,
  });

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthNames[date.month - 1]}';
  }

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  bool _isPausedDay(DateTime date) {
    final from = pausedFrom;
    final until = pausedUntil;
    if (from == null || until == null) return false;

    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(until.year, until.month, until.day);
    return !day.isBefore(start) && !day.isAfter(end);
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
        final currentJuz = current.startPosition.juz;
        final nextJuz = next.startPosition.juz;
        final isJuzTransition = currentJuz != nextJuz;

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
                        'Masuk Juz $nextJuz',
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

        // Bacaan yang benar-benar diselesaikan tetap "Selesai" walau harinya
        // berada di dalam rentang jeda (Mode Jeda §9).
        final isPausedDay =
            !isCompleted &&
            (schedule.status == 'paused' ||
                _isPausedDay(schedule.scheduledDate));

        return _buildCompactCard(
          context: context,
          schedule: schedule,
          isToday: isToday,
          isCompleted: isCompleted,
          isMissed: isMissed,
          isPaused: isPausedDay,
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
    required bool isPaused,
    required dynamic colors,
    required dynamic typography,
    required bool isDark,
  }) {
    final startPage = schedule.startPosition.page ?? 1;
    final endPage = schedule.endPosition.page ?? 1;
    final pageCount = (endPage - startPage + 1).clamp(1, 604);
    final startJuz = schedule.startPosition.juz;
    final endJuz = schedule.endPosition.juz;
    final juzText = (startJuz != null && endJuz != null && startJuz != endJuz)
        ? "Juz $startJuz–$endJuz"
        : (startJuz != null ? "Juz $startJuz" : null);

    final isUpcoming = !isCompleted && !isMissed && !isToday && !isPaused;

    return Container(
      decoration: BoxDecoration(
        color: isToday
            ? (isDark ? const Color(0xFF1B221E) : const Color(0xFFF4FAF6))
            : colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: isToday
              ? colors.accent.withValues(alpha: isDark ? 0.6 : 0.45)
              : (isCompleted
                    ? colors.edgeSoft
                    : colors.edge.withValues(alpha: isDark ? 0.6 : 0.4)),
          width: isToday ? 1.2 : 1.0,
        ),
        boxShadow: isToday
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: isDark ? 0.10 : 0.05),
                  blurRadius: 10.0,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.02),
                  blurRadius: 4.0,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Day info + Verse title + Status/Estimate Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Minimalist Day Indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7.0,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: isToday
                      ? colors.accent.withValues(alpha: isDark ? 0.25 : 0.15)
                      : colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.8),
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: Text(
                  'HARI ${schedule.dayNumber}',
                  style: typography.caption.copyWith(
                    color: isToday ? colors.accent : colors.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8.0),
              // Surah & Verse Range
              Expanded(
                child: Text(
                  schedule.formattedVerseRange,
                  style: typography.body.copyWith(
                    color: isMissed ? colors.muted : colors.ink,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (schedule.reflection != null) ...[
                const SizedBox(width: 6.0),
                ReflectionBadge(
                  emoji: schedule.reflection!.feelingEmoji,
                  label: schedule.reflection!.feelingLabel,
                  isCompact: true,
                  onTap: () {
                    ReflectionHistoryDialog.show(
                      context,
                      reflection: schedule.reflection!,
                      dayText: 'Hari ${schedule.dayNumber}',
                    );
                  },
                ),
              ],
              const SizedBox(width: 8.0),
              // Trailing Status / Est. Pill
              _buildTrailingEmblem(
                schedule: schedule,
                isToday: isToday,
                isCompleted: isCompleted,
                isMissed: isMissed,
                isPaused: isPaused,
                isUpcoming: isUpcoming,
                colors: colors,
                typography: typography,
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 8.0),

          // Footer Row: Clean Meta with Lucide Icons
          Row(
            children: [
              if (juzText != null) ...[
                Icon(
                  LucideIcons.bookmark,
                  size: 11.5,
                  color: isToday ? colors.accent : colors.muted,
                ),
                const SizedBox(width: 3.5),
                Text(
                  juzText,
                  style: typography.caption.copyWith(
                    color: isToday ? colors.accent : colors.muted,
                    fontSize: 11.0,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                Text(
                  '  •  ',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.0,
                  ),
                ),
              ],
              Icon(LucideIcons.bookOpen, size: 11.5, color: colors.muted),
              const SizedBox(width: 3.5),
              Text(
                'Hal. $startPage–$endPage ($pageCount hal)',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (schedule.verseCount != null && schedule.verseCount! > 0) ...[
                Text(
                  '  •  ',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.0,
                  ),
                ),
                Text(
                  '${schedule.verseCount} ayat',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const Spacer(),
              Icon(
                LucideIcons.calendar,
                size: 11.0,
                color: isToday ? colors.accent : colors.faint,
              ),
              const SizedBox(width: 3.5),
              Text(
                _formatDate(schedule.scheduledDate),
                style: typography.caption.copyWith(
                  color: isToday ? colors.accent : colors.faint,
                  fontSize: 10.5,
                  fontWeight: isToday ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrailingEmblem({
    required KhatamSchedule schedule,
    required bool isToday,
    required bool isCompleted,
    required bool isMissed,
    required bool isPaused,
    required bool isUpcoming,
    required dynamic colors,
    required dynamic typography,
    required bool isDark,
  }) {
    if (isCompleted) {
      return Container(
        width: 22.0,
        height: 22.0,
        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
        child: Icon(LucideIcons.check, size: 12.0, color: colors.onAccent),
      );
    }

    if (isToday) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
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

    // Hari jeda bukan hari gagal: label netral, tanpa warna peringatan.
    if (isPaused) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.75),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.pause, size: 10.0, color: colors.muted),
            const SizedBox(width: 3.5),
            Text(
              'Dijeda',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (isMissed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(5.0),
        ),
        child: Text(
          'Terlewat',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.0,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    if (isUpcoming &&
        schedule.estimatedReading != null &&
        schedule.estimatedReading!.isNotEmpty) {
      final est = schedule.estimatedReading!.startsWith('~')
          ? schedule.estimatedReading!
          : '~${schedule.estimatedReading}';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
        decoration: BoxDecoration(
          color: colors.edgeSoft.withValues(alpha: isDark ? 0.6 : 0.75),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.clock, size: 10.0, color: colors.muted),
            const SizedBox(width: 3.5),
            Text(
              est,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
