import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/plan_pause.dart';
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

  /// Seluruh riwayat jeda rencana (Mode Jeda). Hari di dalam rentang jeda
  /// ditandai netral "Dijeda" — bukan "Terlewat", karena jeda bukan kegagalan.
  final List<PlanPause> pauses;

  const PlanTimelineList({
    super.key,
    required this.schedules,
    this.currentScheduleId,
    this.emptyMessage,
    this.pauses = const [],
  });

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthNames[date.month - 1]}';
  }

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  bool _isPausedDay(DateTime date) => pauses.any((pause) => pause.covers(date));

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
    final startPage = schedule.startPosition.page;
    final endPage = schedule.endPosition.page;
    final pageCount = (endPage - startPage + 1).clamp(1, 604);
    final startJuz = schedule.startPosition.juz;
    final endJuz = schedule.endPosition.juz;
    final juzText = (startJuz > 0 && endJuz > 0 && startJuz != endJuz)
        ? "Juz $startJuz–$endJuz"
        : (startJuz > 0 ? "Juz $startJuz" : null);

    final isUpcoming = !isCompleted && !isMissed && !isToday && !isPaused;
    final hasPartialProgress =
        isMissed && schedule.formattedLastReadPosition != null;

    // Identitas warna status — dipakai rail kiri + aksen halus, supaya tiap
    // item langsung terbaca statusnya tanpa harus membaca labelnya.
    final statusColor = isCompleted
        ? colors.accent
        : isToday
        ? colors.accent
        : isMissed
        ? colors.danger
        : colors.muted;

    final cardSurface = isToday
        ? (isDark ? const Color(0xFF1B221E) : const Color(0xFFF4FAF6))
        : colors.surface;

    return Container(
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: isToday
              ? colors.accent.withValues(alpha: isDark ? 0.6 : 0.45)
              : colors.edge.withValues(alpha: isDark ? 0.5 : 0.35),
          width: isToday ? 1.2 : 1.0,
        ),
        boxShadow: isToday
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: isDark ? 0.18 : 0.10),
                  blurRadius: 18.0,
                  offset: const Offset(0, 5),
                ),
                BoxShadow(
                  color: colors.accent.withValues(alpha: isDark ? 0.08 : 0.04),
                  blurRadius: 4.0,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.08),
                  blurRadius: 14.0,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
                  blurRadius: 4.0,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Rail status kiri ────────────────────────────────────────
            Container(
              width: 3.5,
              decoration: BoxDecoration(
                color: statusColor.withValues(
                  alpha: isCompleted || isToday ? 1.0 : 0.55,
                ),
              ),
            ),
            // ── Konten ─────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: HARI X (kiri) + status emblem (kanan)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 3.0,
                          ),
                          decoration: BoxDecoration(
                            color: isToday
                                ? colors.accent.withValues(
                                    alpha: isDark ? 0.25 : 0.15,
                                  )
                                : colors.edgeSoft.withValues(
                                    alpha: isDark ? 0.6 : 0.8,
                                  ),
                            borderRadius: BorderRadius.circular(7.0),
                          ),
                          child: Text(
                            'HARI ${schedule.dayNumber}',
                            style: typography.caption.copyWith(
                              color: isToday ? colors.accent : colors.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Refleksi (emoji perasaan) — di samping emblem status
                        if (schedule.reflection != null) ...[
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
                          const SizedBox(width: 6.0),
                        ],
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

                    const SizedBox(height: 9.0),

                    // Rentang ayat — elemen utama, lebih tegas
                    Text(
                      schedule.formattedVerseRange,
                      style: typography.body.copyWith(
                        color: isMissed ? colors.muted : colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Meta "Terakhir dibaca ..." untuk hari terlewat yang
                    // sempat dibaca sebagian.
                    if (hasPartialProgress) ...[
                      const SizedBox(height: 7.0),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 4.0,
                        ),
                        decoration: BoxDecoration(
                          color: colors.miss.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(7.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.arrowRight,
                              size: 12.0,
                              color: colors.danger,
                            ),
                            const SizedBox(width: 4.0),
                            Text(
                              'Terakhir dibaca ${schedule.formattedLastReadPosition}',
                              style: typography.caption.copyWith(
                                color: colors.danger,
                                fontSize: 11.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 10.0),

                    // Footer meta — ikon + pemisah titik yang konsisten
                    Wrap(
                      spacing: 12.0,
                      runSpacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (juzText != null)
                          _MetaItem(
                            icon: LucideIcons.bookmark,
                            label: juzText,
                            color: isToday ? colors.accent : colors.muted,
                          ),
                        _MetaItem(
                          icon: LucideIcons.bookOpen,
                          label: 'Hal. $startPage–$endPage ($pageCount hal)',
                          color: colors.muted,
                        ),
                        if (schedule.verseCount != null &&
                            schedule.verseCount! > 0)
                          _MetaItem(
                            icon: LucideIcons.listOrdered,
                            label: '${schedule.verseCount} ayat',
                            color: colors.muted,
                          ),
                        _MetaItem(
                          icon: LucideIcons.calendar,
                          label: _formatDate(schedule.scheduledDate),
                          color: isToday ? colors.accent : colors.faint,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Gradasi hijau identik dengan tanda "selesai" di kalender
          // Konsistensi Baca (qf_consistency_heatmap.dart).
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
                : const [Color(0xFF22C55E), Color(0xFF15803D)],
          ),
          boxShadow: [
            BoxShadow(
              color:
                  (isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A))
                      .withValues(alpha: isDark ? 0.22 : 0.30),
              blurRadius: 4.5,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Icon(
          LucideIcons.check,
          size: 12.0,
          color: isDark ? Colors.black : Colors.white,
        ),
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

/// Item meta footer (ikon + teks kecil) — konsisten di seluruh card timeline.
class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11.5, color: color),
        const SizedBox(width: 4.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: color,
            fontSize: 11.0,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
